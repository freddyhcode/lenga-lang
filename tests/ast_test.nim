import std/unittest
import ../src/lenga/ast

suite "ast":
  test "crea valores simples con su tipo":
    check newNil().kind == lkNil
    check typeName(newNil()) == "nil"
    check newBool(true).bVal == true
    check typeName(newBool(true)) == "bool"
    check newInt(42).iVal == 42
    check typeName(newInt(42)) == "int"
    check newFloat(3.5).fVal == 3.5
    check typeName(newFloat(3.5)) == "float"
    check newStr("hola").sVal == "hola"
    check typeName(newStr("hola")) == "string"
    check newSymbol("x").symVal == "x"
    check typeName(newSymbol("x")) == "symbol"
    check newBuiltin("print").builtinName == "print"
    check typeName(newBuiltin("print")) == "builtin"

  test "guarda la posición del código fuente":
    let value = newInt(42, line = 3, column = 7)
    check value.line == 3
    check value.column == 7

  test "$ muestra strings sin comillas y repr con comillas":
    let value = newStr("hola")
    check $value == "hola"
    check repr(value) == "\"hola\""

  test "repr escapa caracteres especiales":
    let value = newStr("a\nb\t\"c\"\\")
    check repr(value) == "\"a\\nb\\t\\\"c\\\"\\\\\""

  test "imprime listas con corchetes y elementos":
    let empty = newList(newSeq[Lval]())
    check $empty == "[]"

    let numbers = newList([newInt(1), newInt(2), newInt(3)])
    check $numbers == "[1, 2, 3]"

    let mixed = newList([newInt(1), newStr("dos"), newBool(true), newNil()])
    check $mixed == "[1, \"dos\", true, nil]"

  test "imprime lambdas y builtins":
    let env = Env()
    let named = newLambda(["x"], [newSymbol("x")], env, name = "cuadrado")
    check $named == "<fn cuadrado>"
    check named.closure == env

    let anonymous = newLambda(["x"], [newSymbol("x")], env)
    check $anonymous == "<fn>"

    check $newBuiltin("print") == "<builtin print>"
