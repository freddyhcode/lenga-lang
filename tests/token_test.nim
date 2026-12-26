import std/unittest
import ../src/lenga/tokens

suite "tokens":
  test "construye un token con todos sus campos":
    let token = Token(kind: tkInt, value: "42", line: 1, column: 1)
    check token.kind == tkInt
    check token.value == "42"
    check token.line == 1
    check token.column == 1

  test "$ de un token muestra tipo, valor y posición":
    let token = Token(kind: tkOperator, value: "+", line: 2, column: 5)
    check $token == "Token(kind: tkOperator, value: \"+\", line: 2, column: 5)"

  test "$ de un TokenKind usa el nombre del enum":
    check $tkLet == "tkLet"
    check $tkLBracket == "tkLBracket"
    check $tkEOF == "tkEOF"

  test "los tokens de palabras clave son distintos entre sí":
    check tkBool != tkNil
    check tkAnd != tkOr
    check tkSymbol != tkOperator