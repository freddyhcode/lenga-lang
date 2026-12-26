type
  TokenKind* = enum
    tkInt
    tkFloat
    tkBool
    tkString
    tkNil
    tkSymbol
    tkOperator
    tkLParen
    tkRParen
    tkLBracket
    tkRBracket
    tkColon
    tkComma
    tkLet
    tkFn
    tkDo
    tkIf
    tkMatch
    tkFor
    tkIn
    tkAnd
    tkOr
    tkNot
    tkElse
    tkEOF

  Token* = object 
    kind*: TokenKind
    value*: string
    line*: int
    column*: int

proc `$`*(token: Token): string =
  return "Token(kind: " & $token.kind & ", value: \"" & token.value & "\", line: " & $token.line & ", column: " & $token.column & ")"