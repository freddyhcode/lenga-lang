import std/unittest
import ../src/lenga/errors
import ../src/lenga/lexer
import ../src/lenga/ast
import ../src/lenga/parser

proc parse(source: string): seq[Lval] =
  return parseProgram(tokenize(source))

proc parseOne(source: string): Lval =
  let expressions = parse(source)
  check expressions.len == 1
  return expressions[0]

proc errorOf(source: string): ref LengaError =
  var found = false
  var message = ""
  var errorLine = 0
  var errorColumn = 0

  try:
    discard parse(source)
  except LengaError as error:
    found = true
    message = error.msg
    errorLine = error.line
    errorColumn = error.column

  if found:
    return newLengaError(message, errorLine, errorColumn)
  return nil

suite "parser":
  test "parsea valores simples":
    check parseOne("42").kind == lkInt
    check $parseOne("42") == "42"
    check $parseOne("3.14") == "3.14"
    check $parseOne("true") == "true"
    check $parseOne("nil") == "nil"
    check astRepr(parseOne("\"hola\"")) == "\"hola\""
    check astRepr(parseOne("x")) == "x"

  test "normaliza listas literales a (list ...)":
    check astRepr(parseOne("[1, 2, 3]")) == "(list 1 2 3)"
    check astRepr(parseOne("[]")) == "(list)"
    check astRepr(parseOne("[1, \"dos\", true,]")) == "(list 1 \"dos\" true)"

  test "parsea llamadas":
    check astRepr(parseOne("(print \"Hola\")")) == "(print \"Hola\")"
    check astRepr(parseOne("(suma 10 20)")) == "(suma 10 20)"
    check astRepr(parseOne("(cuadrado 6)")) == "(cuadrado 6)"

  test "respeta la precedencia de operadores":
    check astRepr(parseOne("(a + b * c)")) == "(+ a (* b c))"
    check astRepr(parseOne("((a + b) * c)")) == "(* (+ a b) c)"
    check astRepr(parseOne("(a - b - c)")) == "(- (- a b) c)"
    check astRepr(parseOne("(a == b + 1)")) == "(== a (+ b 1))"
    check astRepr(parseOne("(a and b or c)")) == "(or (and a b) c)"
    check astRepr(parseOne("(a || b && c)")) == "(|| a (&& b c))"

  test "parsea operadores prefijos y unarios":
    check astRepr(parseOne("(+ 1 2)")) == "(+ 1 2)"
    check astRepr(parseOne("(!false)")) == "(! false)"
    check astRepr(parseOne("(not a)")) == "(not a)"
    check astRepr(parseOne("(- 5)")) == "(- 5)"
    check astRepr(parseOne("(x * -2)")) == "(* x (- 2))"
    check astRepr(parseOne("(let x: -10)")) == "(let x (- 10))"

  test "parsea let simple y estructurado":
    check astRepr(parseOne("(let x: 10)")) == "(let x 10)"
    check astRepr(parseOne("(let [base: 10, altura: 5] ((base * altura) / 2))")) ==
      "(let ((base 10) (altura 5)) (/ (* base altura) 2))"

  test "parsea fn con nombre, anónima y de varias expresiones":
    check astRepr(parseOne("(fn cuadrado (x) (x * x))")) == "(fn cuadrado (x) (* x x))"
    check astRepr(parseOne("(fn (x, y) (x + y))")) == "(fn (x y) (+ x y))"
    check astRepr(parseOne("(fn f (x) (print x) (x + 1))")) == "(fn f (x) (print x) (+ x 1))"

  test "parsea if con y sin rama falsa":
    check astRepr(parseOne("(if (a > 0) 1 2)")) == "(if (> a 0) 1 2)"
    check astRepr(parseOne("(if c (print \"si\"))")) == "(if c (print \"si\"))"

  test "parsea do, for y match":
    check astRepr(parseOne("(do (let a: 10) (let b: 20) (a + b))")) ==
      "(do (let a 10) (let b 20) (+ a b))"
    check astRepr(parseOne("(for [x in [1, 2, 3]] (print x))")) ==
      "(for x (list 1 2 3) (print x))"
    check astRepr(parseOne("(match estado [\"activo\": \"En línea\"] [else: \"Desconocido\"])")) ==
      "(match estado (\"activo\" \"En línea\") (else \"Desconocido\"))"

  test "parsea un programa con varias expresiones":
    let expressions = parse("(let x: 1)\n(print x)")
    check expressions.len == 2
    check astRepr(expressions[0]) == "(let x 1)"
    check astRepr(expressions[1]) == "(print x)"

  test "error por paréntesis sin cerrar":
    let error = errorOf("(+ 1 2")
    check error != nil
    check error.msg == "se esperaba ')' al cerrar la expresión, se encontró fin de archivo"
    check error.line == 1
    check error.column == 7

  test "error por let sin dos puntos":
    let error = errorOf("(let x 10)")
    check error != nil
    check error.msg == "se esperaba ':' después del nombre en 'let', se encontró '10'"

  test "error por if con demasiadas ramas":
    let error = errorOf("(if a b c d)")
    check error != nil
    check error.msg == "'if' admite como máximo una condición y dos ramas"

  test "error por parámetro duplicado":
    let error = errorOf("(fn f (x, x) x)")
    check error != nil
    check error.msg == "parámetro duplicado: 'x'"
    check error.line == 1
    check error.column == 11

  test "error por lista sin coma":
    let error = errorOf("[1 2]")
    check error != nil
    check error.msg == "se esperaba ',' o ']' en la lista, se encontró '2'"

  test "error por match sin cláusulas":
    let error = errorOf("(match x)")
    check error != nil
    check error.msg == "'match' necesita al menos una cláusula"

  test "error por do vacío":
    let error = errorOf("(do)")
    check error != nil
    check error.msg == "'do' necesita al menos una expresión"
