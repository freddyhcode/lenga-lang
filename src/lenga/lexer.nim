import tokens
import errors

type
  Lexer* = object 
    source*: string
    position*: int
    line*: int
    column*: int

# Crea un lexer listo para recorrer
proc initLexer*(source: string): Lexer =
  return Lexer(source: source, position: 0, line: 1, column: 1)

# Indica si quedan caracteres por leer
proc hasNext*(lexer: Lexer): bool =
  return lexer.position < lexer.source.len

# Devuelve el caracter actual sin avanzar
proc currentChar*(lexer: Lexer): char = 
  return lexer.source[lexer.position]

# Mira un caracter mas adelante sin consumirlo
proc peekChar*(lexer: Lexer, offset: int = 1): char =
  let index = lexer.position + offset
  if index < lexer.source.len:
    return lexer.source[index]
  return '\0'

# Consume el caracter actual y actualiza la linea y columna
proc advance*(lexer: var Lexer): char =
  let ch = lexer.source[lexer.position]
  lexer.position += 1
  if ch == '\n':
    lexer.line += 1
    lexer.column = 1
  else:
    lexer.column += 1
  return ch

# salta espacios en blanco y comentarios con ';'
proc skipIgnored*(lexer: var Lexer) = 
  while lexer.hasNext():
    let ch = lexer.currentChar()
    if ch in {' ', '\t', '\r', '\n'}:
      discard lexer.advance()
    elif ch == ';':
      while lexer.hasNext() and lexer.currentChar() != '\n':
        discard lexer.advance()
    else:
      return

proc isIdentifierStart(ch: char): bool =
  return ch in {'a'..'z', 'A'..'Z', '_'}

proc isIdentifierPart(ch: char): bool =
  return ch in {'a'..'z', 'A'..'Z', '0'..'9', '_'}

# Clasifica una palabra como palabra clave o símbolo
proc keywordKind(word: string): TokenKind =
  case word
  of "let": tkLet
  of "fn": tkFn
  of "do": tkDo
  of "if": tkIf
  of "match": tkMatch
  of "for": tkFor
  of "in": tkIn
  of "and": tkAnd
  of "or": tkOr
  of "not": tkNot
  of "else": tkElse
  of "true", "false": tkBool
  of "nil": tkNil
  else: tkSymbol

# Lee un identificador o palabra clave
proc readWord(lexer: var Lexer): string =
  result = ""
  while lexer.hasNext() and isIdentifierPart(lexer.currentChar()):
    result.add(lexer.advance())

# Lee un entero o un flotante (dígitos, punto y dígitos)
proc readNumber(lexer: var Lexer): Token =
  let line = lexer.line
  let column = lexer.column
  var text = ""

  while lexer.hasNext() and lexer.currentChar() in {'0'..'9'}:
    text.add(lexer.advance())

  if lexer.hasNext() and lexer.currentChar() == '.' and lexer.peekChar() in {'0'..'9'}:
    text.add(lexer.advance())
    while lexer.hasNext() and lexer.currentChar() in {'0'..'9'}:
      text.add(lexer.advance())
    return Token(kind: tkFloat, value: text, line: line, column: column)

  return Token(kind: tkInt, value: text, line: line, column: column)

# Lee un string entre comillas dobles y resuelve sus escapes
proc readString(lexer: var Lexer): Token =
  let line = lexer.line
  let column = lexer.column
  discard lexer.advance()
  var value = ""

  while lexer.hasNext():
    let ch = lexer.currentChar()
    if ch == '"':
      discard lexer.advance()
      return Token(kind: tkString, value: value, line: line, column: column)
    if ch == '\n':
      raise newLengaError("string sin cerrar", line, column)
    if ch == '\\':
      let escapeLine = lexer.line
      let escapeColumn = lexer.column
      discard lexer.advance()
      if not lexer.hasNext():
        raise newLengaError("string sin cerrar", line, column)
      let escaped = lexer.advance()
      case escaped
      of 'n': value.add('\n')
      of 't': value.add('\t')
      of 'r': value.add('\r')
      of '\\': value.add('\\')
      of '"': value.add('"')
      else:
        raise newLengaError("escape inválido: \\" & escaped, escapeLine, escapeColumn)
    else:
      value.add(lexer.advance())

  raise newLengaError("string sin cerrar", line, column)

# Lee un operador de uno o dos caracteres
proc readOperator(lexer: var Lexer): Token =
  let line = lexer.line
  let column = lexer.column
  let first = lexer.advance()
  var pair = ""
  if lexer.hasNext():
    let second = lexer.currentChar()
    pair = $first & $second
  if pair in ["==", "!=", "<=", ">=", "&&", "||"]:
    discard lexer.advance()
    return Token(kind: tkOperator, value: pair, line: line, column: column)
  if first in {'+', '-', '*', '/', '%', '<', '>', '!'}:
    return Token(kind: tkOperator, value: $first, line: line, column: column)
  if first == '=':
    raise newLengaError("'=' no es un operador válido; usa '==' para comparar", line, column)
  raise newLengaError("operador incompleto: '" & $first & "'", line, column)

# Devuelve el siguiente token y avanza por el código fuente
proc readNext*(lexer: var Lexer): Token =
  lexer.skipIgnored()

  if not lexer.hasNext():
    return Token(kind: tkEOF, value: "", line: lexer.line, column: lexer.column)

  let line = lexer.line
  let column = lexer.column
  let ch = lexer.currentChar()

  case ch
  of '(':
    discard lexer.advance()
    return Token(kind: tkLParen, value: "(", line: line, column: column)
  of ')':
    discard lexer.advance()
    return Token(kind: tkRParen, value: ")", line: line, column: column)
  of '[':
    discard lexer.advance()
    return Token(kind: tkLBracket, value: "[", line: line, column: column)
  of ']':
    discard lexer.advance()
    return Token(kind: tkRBracket, value: "]", line: line, column: column)
  of ':':
    discard lexer.advance()
    return Token(kind: tkColon, value: ":", line: line, column: column)
  of ',':
    discard lexer.advance()
    return Token(kind: tkComma, value: ",", line: line, column: column)
  of '"':
    return lexer.readString()
  else:
    discard

  if ch in {'0'..'9'}:
    return lexer.readNumber()

  if isIdentifierStart(ch):
    let word = lexer.readWord()
    return Token(kind: keywordKind(word), value: word, line: line, column: column)

  if ch in {'+', '-', '*', '/', '%', '<', '>', '!', '=', '&', '|'}:
    return lexer.readOperator()

  raise newLengaError("carácter inesperado: '" & ch & "'", line, column)

# Convierte todo el código fuente en una lista de tokens terminada en EOF
proc tokenize*(source: string): seq[Token] =
  var lexer = initLexer(source)
  while true:
    let token = lexer.readNext()
    result.add(token)
    if token.kind == tkEOF:
      break