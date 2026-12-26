import std/strutils
import tokens
import ast
import errors

type
  Parser* = object
    tokens*: seq[Token]
    position*: int

# Crea un parser a partir de la lista de tokens
proc initParser*(tokens: seq[Token]): Parser =
  return Parser(tokens: tokens, position: 0)

# Devuelve el token actual sin avanzar
proc currentToken*(parser: Parser): Token =
  return parser.tokens[parser.position]

# Consume y devuelve el token actual
proc advance*(parser: var Parser): Token =
  result = parser.tokens[parser.position]
  if result.kind != tkEOF:
    parser.position += 1
  return result

# Indica si el token actual es del tipo indicado
proc check*(parser: Parser, kind: TokenKind): bool =
  return parser.currentToken().kind == kind

# Describe un token para los mensajes de error
proc describeToken(token: Token): string =
  if token.kind == tkEOF:
    return "fin de archivo"
  return "'" & token.value & "'"

# Exige un tipo de token o lanza un error con línea y columna
proc expect*(parser: var Parser, kind: TokenKind, message: string): Token =
  let token = parser.currentToken()
  if token.kind != kind:
    raise newLengaError(message & ", se encontró " & describeToken(token), token.line, token.column)
  return parser.advance()

# Indica si el token es un operador infijo
proc isOperatorToken(token: Token): bool =
  return token.kind in {tkOperator, tkAnd, tkOr}

# Precedencia de un operador infijo (0 si no es operador)
proc precedence(op: string): int =
  case op
  of "||", "or": 1
  of "&&", "and": 2
  of "==", "!=", "<", "<=", ">", ">=": 3
  of "+", "-": 4
  of "*", "/", "%": 5
  else: 0

proc parseExpr*(parser: var Parser): Lval

# Parsea operadores infijos con precedencia y asociatividad a la izquierda
proc parseInfix(parser: var Parser, left: Lval, minPrecedence: int = 1): Lval =
  var lhs = left
  while true:
    let token = parser.currentToken()
    if not isOperatorToken(token):
      break
    let op = token.value
    let prec = precedence(op)
    if prec == 0:
      raise newLengaError("operador inesperado: '" & op & "'", token.line, token.column)
    if prec < minPrecedence:
      break
    discard parser.advance()
    var rhs = parser.parseExpr()
    while true:
      let next = parser.currentToken()
      if not isOperatorToken(next):
        break
      let nextPrec = precedence(next.value)
      if nextPrec > prec:
        rhs = parser.parseInfix(rhs, nextPrec)
      else:
        break
    lhs = newList([newSymbol(op, token.line, token.column), lhs, rhs], token.line, token.column)
  return lhs

# Parsea un binding simple o una lista de bindings: (let x: 10)
proc parseLet(parser: var Parser, line, column: int): Lval =
  if parser.check(tkLBracket):
    discard parser.advance()
    var bindings: seq[Lval] = @[]

    if not parser.check(tkRBracket):
      while true:
        let nameToken = expect(parser, tkSymbol, "se esperaba el nombre de un binding en 'let'")
        discard expect(parser, tkColon, "se esperaba ':' después del nombre del binding")
        let value = parser.parseExpr()
        bindings.add(newList([newSymbol(nameToken.value, nameToken.line, nameToken.column), value], nameToken.line, nameToken.column))
        if parser.check(tkComma):
          discard parser.advance()
          if parser.check(tkRBracket):
            break
        else:
          break

    discard expect(parser, tkRBracket, "se esperaba ']' al cerrar los bindings de 'let'")

    if parser.check(tkRParen) or parser.check(tkEOF):
      let token = parser.currentToken()
      raise newLengaError("'let' necesita al menos una expresión de cuerpo", token.line, token.column)

    var items: seq[Lval] = @[newSymbol("let", line, column), newList(bindings, line, column)]
    while not parser.check(tkRParen) and not parser.check(tkEOF):
      items.add(parser.parseExpr())
    discard expect(parser, tkRParen, "se esperaba ')' al cerrar 'let'")
    return newList(items, line, column)

  let nameToken = expect(parser, tkSymbol, "se esperaba el nombre de la variable en 'let'")
  discard expect(parser, tkColon, "se esperaba ':' después del nombre en 'let'")
  let value = parser.parseExpr()
  discard expect(parser, tkRParen, "se esperaba ')' al cerrar 'let'")
  return newList([newSymbol("let", line, column), newSymbol(nameToken.value, nameToken.line, nameToken.column), value], line, column)

# Parsea una función anónima o con nombre: (fn nombre (a, b) cuerpo...)
proc parseFn(parser: var Parser, line, column: int): Lval =
  var name = ""
  if parser.check(tkSymbol):
    name = parser.advance().value

  discard expect(parser, tkLParen, "se esperaba '(' con los parámetros de 'fn'")
  var params: seq[Lval] = @[]
  var paramNames: seq[string] = @[]

  if not parser.check(tkRParen):
    while true:
      let paramToken = expect(parser, tkSymbol, "se esperaba el nombre de un parámetro")
      if paramToken.value in paramNames:
        raise newLengaError("parámetro duplicado: '" & paramToken.value & "'", paramToken.line, paramToken.column)
      paramNames.add(paramToken.value)
      params.add(newSymbol(paramToken.value, paramToken.line, paramToken.column))
      if parser.check(tkComma):
        discard parser.advance()
        if parser.check(tkRParen):
          break
      elif parser.check(tkRParen):
        break
      else:
        let token = parser.currentToken()
        raise newLengaError("se esperaba ',' o ')' en los parámetros de 'fn', se encontró " & describeToken(token), token.line, token.column)

  discard expect(parser, tkRParen, "se esperaba ')' al cerrar los parámetros de 'fn'")

  var body: seq[Lval] = @[]
  while not parser.check(tkRParen) and not parser.check(tkEOF):
    body.add(parser.parseExpr())

  if body.len == 0:
    let token = parser.currentToken()
    raise newLengaError("'fn' necesita al menos una expresión de cuerpo", token.line, token.column)

  discard expect(parser, tkRParen, "se esperaba ')' al cerrar 'fn'")

  if name.len > 0:
    var items: seq[Lval] = @[newSymbol("fn", line, column), newSymbol(name, line, column), newList(params, line, column)]
    for expr in body:
      items.add(expr)
    return newList(items, line, column)

  var items: seq[Lval] = @[newSymbol("fn", line, column), newList(params, line, column)]
  for expr in body:
    items.add(expr)
  return newList(items, line, column)

# Parsea un condicional: (if condición entonces sino?)
proc parseIf(parser: var Parser, line, column: int): Lval =
  var items: seq[Lval] = @[newSymbol("if", line, column)]
  items.add(parser.parseExpr())
  items.add(parser.parseExpr())

  if not parser.check(tkRParen) and not parser.check(tkEOF):
    items.add(parser.parseExpr())

  if not parser.check(tkRParen):
    let token = parser.currentToken()
    raise newLengaError("'if' admite como máximo una condición y dos ramas", token.line, token.column)

  discard parser.advance()
  return newList(items, line, column)

# Parsea un bloque secuencial: (do expr...)
proc parseDo(parser: var Parser, line, column: int): Lval =
  var items: seq[Lval] = @[newSymbol("do", line, column)]
  while not parser.check(tkRParen) and not parser.check(tkEOF):
    items.add(parser.parseExpr())

  if items.len == 1:
    let token = parser.currentToken()
    raise newLengaError("'do' necesita al menos una expresión", token.line, token.column)

  discard expect(parser, tkRParen, "se esperaba ')' al cerrar 'do'")
  return newList(items, line, column)

# Parsea una iteración: (for [nombre in lista] cuerpo...)
proc parseFor(parser: var Parser, line, column: int): Lval =
  discard expect(parser, tkLBracket, "se esperaba '[' después de 'for'")
  let nameToken = expect(parser, tkSymbol, "se esperaba el nombre de la variable en 'for'")
  discard expect(parser, tkIn, "se esperaba 'in' en 'for'")
  let iterable = parser.parseExpr()
  discard expect(parser, tkRBracket, "se esperaba ']' al cerrar el encabezado de 'for'")

  var items: seq[Lval] = @[
    newSymbol("for", line, column),
    newSymbol(nameToken.value, nameToken.line, nameToken.column),
    iterable
  ]

  while not parser.check(tkRParen) and not parser.check(tkEOF):
    items.add(parser.parseExpr())

  if items.len == 3:
    let token = parser.currentToken()
    raise newLengaError("'for' necesita al menos una expresión de cuerpo", token.line, token.column)

  discard expect(parser, tkRParen, "se esperaba ')' al cerrar 'for'")
  return newList(items, line, column)

# Parsea una bifurcación por patrones: (match valor [patrón: resultado] ...)
proc parseMatch(parser: var Parser, line, column: int): Lval =
  var items: seq[Lval] = @[newSymbol("match", line, column), parser.parseExpr()]

  while parser.check(tkLBracket):
    let openToken = parser.advance()
    var pattern: Lval

    if parser.check(tkElse):
      let elseToken = parser.advance()
      pattern = newSymbol("else", elseToken.line, elseToken.column)
    else:
      pattern = parser.parseExpr()

    discard expect(parser, tkColon, "se esperaba ':' después del patrón en 'match'")
    let resultExpr = parser.parseExpr()
    discard expect(parser, tkRBracket, "se esperaba ']' al cerrar la cláusula de 'match'")
    items.add(newList([pattern, resultExpr], openToken.line, openToken.column))

  if items.len == 2:
    let token = parser.currentToken()
    raise newLengaError("'match' necesita al menos una cláusula", token.line, token.column)

  discard expect(parser, tkRParen, "se esperaba ')' al cerrar 'match'")
  return newList(items, line, column)

# Parsea una lista literal y la convierte en una llamada a (list ...)
proc parseListLiteral(parser: var Parser): Lval =
  let openToken = parser.advance()
  var items: seq[Lval] = @[newSymbol("list", openToken.line, openToken.column)]

  if parser.check(tkRBracket):
    discard parser.advance()
    return newList(items, openToken.line, openToken.column)

  while true:
    items.add(parser.parseExpr())
    if parser.check(tkComma):
      discard parser.advance()
      if parser.check(tkRBracket):
        break
    elif parser.check(tkRBracket):
      break
    else:
      let token = parser.currentToken()
      raise newLengaError("se esperaba ',' o ']' en la lista, se encontró " & describeToken(token), token.line, token.column)

  discard expect(parser, tkRBracket, "se esperaba ']' al cerrar la lista")
  return newList(items, openToken.line, openToken.column)

# Parsea una expresión entre paréntesis: forma especial, operador o llamada
proc parseParen(parser: var Parser): Lval =
  let openToken = parser.advance()
  let line = openToken.line
  let column = openToken.column
  let token = parser.currentToken()

  case token.kind
  of tkLet:
    discard parser.advance()
    return parser.parseLet(line, column)
  of tkFn:
    discard parser.advance()
    return parser.parseFn(line, column)
  of tkIf:
    discard parser.advance()
    return parser.parseIf(line, column)
  of tkMatch:
    discard parser.advance()
    return parser.parseMatch(line, column)
  of tkFor:
    discard parser.advance()
    return parser.parseFor(line, column)
  of tkDo:
    discard parser.advance()
    return parser.parseDo(line, column)
  of tkOperator, tkAnd, tkOr, tkNot:
    let opToken = parser.advance()
    var items: seq[Lval] = @[newSymbol(opToken.value, line, column)]
    while not parser.check(tkRParen) and not parser.check(tkEOF):
      items.add(parser.parseExpr())
    discard expect(parser, tkRParen, "se esperaba ')' al cerrar la expresión")
    return newList(items, line, column)
  else:
    discard

  let first = parser.parseExpr()
  var node: Lval

  if isOperatorToken(parser.currentToken()):
    node = parser.parseInfix(first)
  else:
    var items: seq[Lval] = @[first]
    while not parser.check(tkRParen) and not parser.check(tkEOF):
      items.add(parser.parseExpr())
    node = newList(items, line, column)

  discard expect(parser, tkRParen, "se esperaba ')' al cerrar la expresión")
  return node

# Convierte el siguiente token o forma en un nodo del AST
proc parseExpr*(parser: var Parser): Lval =
  let token = parser.currentToken()

  if token.kind == tkOperator and token.value == "-":
    discard parser.advance()
    let operand = parser.parseExpr()
    return newList([newSymbol("-", token.line, token.column), operand], token.line, token.column)

  if (token.kind == tkOperator and token.value == "!") or token.kind == tkNot:
    discard parser.advance()
    let operand = parser.parseExpr()
    let op = if token.kind == tkNot: "not" else: "!"
    return newList([newSymbol(op, token.line, token.column), operand], token.line, token.column)

  case token.kind
  of tkInt:
    discard parser.advance()
    try:
      return newInt(int64(parseInt(token.value)), token.line, token.column)
    except ValueError:
      raise newLengaError("número entero inválido: " & token.value, token.line, token.column)
  of tkFloat:
    discard parser.advance()
    try:
      return newFloat(parseFloat(token.value), token.line, token.column)
    except ValueError:
      raise newLengaError("número flotante inválido: " & token.value, token.line, token.column)
  of tkBool:
    discard parser.advance()
    return newBool(token.value == "true", token.line, token.column)
  of tkString:
    discard parser.advance()
    return newStr(token.value, token.line, token.column)
  of tkNil:
    discard parser.advance()
    return newNil(token.line, token.column)
  of tkSymbol:
    discard parser.advance()
    return newSymbol(token.value, token.line, token.column)
  of tkLParen:
    return parser.parseParen()
  of tkLBracket:
    return parser.parseListLiteral()
  else:
    raise newLengaError("expresión inesperada: " & describeToken(token), token.line, token.column)

# Convierte una lista completa de tokens en las expresiones del programa
proc parseProgram*(input: seq[Token]): seq[Lval] =
  var parser = initParser(input)
  while not parser.check(tkEOF):
    result.add(parser.parseExpr())
