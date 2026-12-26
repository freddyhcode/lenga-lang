import std/unittest
import ../src/lenga/lexer
import ../src/lenga/errors
import ../src/lenga/tokens

proc errorOf(source: string): ref LengaError =
  # Ejecuta el lexer y devuelve el error producido, si lo hay
  var found = false
  var message = ""
  var errorLine = 0
  var errorColumn = 0

  try:
    discard tokenize(source)
  except LengaError as error:
    found = true
    message = error.msg
    errorLine = error.line
    errorColumn = error.column

  if found:
    return newLengaError(message, errorLine, errorColumn)
  return nil

suite "lexer":
  test "tokeniza un let completo":
    let tokens = tokenize("(let x: 42)")
    check tokens.len == 7
    check tokens[0].kind == tkLParen
    check tokens[1].kind == tkLet
    check tokens[2].kind == tkSymbol
    check tokens[2].value == "x"
    check tokens[3].kind == tkColon
    check tokens[4].kind == tkInt
    check tokens[4].value == "42"
    check tokens[5].kind == tkRParen
    check tokens[6].kind == tkEOF

  test "distingue enteros y flotantes":
    let tokens = tokenize("42 3.14 0")
    check tokens[0].kind == tkInt
    check tokens[0].value == "42"
    check tokens[1].kind == tkFloat
    check tokens[1].value == "3.14"
    check tokens[2].kind == tkInt

  test "lee strings con escapes":
    let tokens = tokenize("\"Hola\\nMundo\\t\\\"Lenga\\\"\\\\\"")
    check tokens.len == 2
    check tokens[0].kind == tkString
    check tokens[0].value == "Hola\nMundo\t\"Lenga\"\\"

  test "reconoce operadores de uno y dos caracteres":
    let tokens = tokenize("+ - * / % == != < <= > >= && || !")
    let expected = @["+", "-", "*", "/", "%", "==", "!=", "<", "<=", ">", ">=", "&&", "||", "!"]
    check tokens.len == expected.len + 1
    for i, value in expected:
      check tokens[i].kind == tkOperator
      check tokens[i].value == value

  test "clasifica palabras clave y booleanos":
    let tokens = tokenize("let fn do if match for in and or not else true false nil foo")
    check tokens[0].kind == tkLet
    check tokens[1].kind == tkFn
    check tokens[2].kind == tkDo
    check tokens[3].kind == tkIf
    check tokens[4].kind == tkMatch
    check tokens[5].kind == tkFor
    check tokens[6].kind == tkIn
    check tokens[7].kind == tkAnd
    check tokens[8].kind == tkOr
    check tokens[9].kind == tkNot
    check tokens[10].kind == tkElse
    check tokens[11].kind == tkBool
    check tokens[11].value == "true"
    check tokens[12].kind == tkBool
    check tokens[13].kind == tkNil
    check tokens[14].kind == tkSymbol
    check tokens[14].value == "foo"

  test "salta comentarios y espacios":
    let tokens = tokenize("42 ; comentario\n  10")
    check tokens.len == 3
    check tokens[0].kind == tkInt
    check tokens[1].kind == tkInt
    check tokens[2].kind == tkEOF

  test "lleva línea y columna":
    let tokens = tokenize("(let x: 1)\n  (x + 2)")
    check tokens[0].line == 1
    check tokens[0].column == 1
    check tokens[5].kind == tkRParen
    check tokens[5].line == 1
    check tokens[5].column == 10
    check tokens[6].kind == tkLParen
    check tokens[6].line == 2
    check tokens[6].column == 3

  test "error por string sin cerrar":
    let error = errorOf("\"hola")
    check error != nil
    check error.msg == "string sin cerrar"
    check error.line == 1
    check error.column == 1

  test "error por escape inválido":
    let error = errorOf("\"a\\q\"")
    check error != nil
    check error.msg == "escape inválido: \\q"
    check error.line == 1
    check error.column == 3

  test "error por carácter inesperado":
    let error = errorOf("42 $ 10")
    check error != nil
    check error.msg == "carácter inesperado: '$'"
    check error.line == 1
    check error.column == 4

  test "error por '=' solo":
    let error = errorOf("a = b")
    check error != nil
    check error.msg == "'=' no es un operador válido; usa '==' para comparar"
    check error.line == 1
    check error.column == 3