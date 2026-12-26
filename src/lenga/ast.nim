import std/tables
import std/strutils

type
  LvalKind* = enum
    lkNil
    lkBool
    lkInt
    lkFloat
    lkString
    lkSymbol
    lkList
    lkLambda
    lkBuiltin

  Env* = ref object
    parent*: Env
    values*: Table[string, Lval]

  Lval* = ref object
    line*: int
    column*: int
    case kind*: LvalKind
    of lkNil:
      discard
    of lkBool:
      bVal*: bool
    of lkInt:
      iVal*: int64
    of lkFloat:
      fVal*: float
    of lkString:
      sVal*: string
    of lkSymbol:
      symVal*: string
    of lkList:
      listVal*: seq[Lval]
    of lkLambda:
      params*: seq[string]
      body*: seq[Lval]
      closure*: Env
      name*: string
    of lkBuiltin:
      builtinName*: string

# Crea el valor nil
proc newNil*(line: int = 0, column: int = 0): Lval =
  return Lval(kind: lkNil, line: line, column: column)

# Crea un valor booleano
proc newBool*(value: bool, line: int = 0, column: int = 0): Lval =
  return Lval(kind: lkBool, bVal: value, line: line, column: column)

# Crea un entero de 64 bits
proc newInt*(value: int64, line: int = 0, column: int = 0): Lval =
  return Lval(kind: lkInt, iVal: value, line: line, column: column)

# Crea un flotante de doble precisión
proc newFloat*(value: float, line: int = 0, column: int = 0): Lval =
  return Lval(kind: lkFloat, fVal: value, line: line, column: column)

# Crea un string
proc newStr*(value: string, line: int = 0, column: int = 0): Lval =
  return Lval(kind: lkString, sVal: value, line: line, column: column)

# Crea un símbolo (variable, palabra clave o forma especial)
proc newSymbol*(value: string, line: int = 0, column: int = 0): Lval =
  return Lval(kind: lkSymbol, symVal: value, line: line, column: column)

# Crea una lista inmutable de valores
proc newList*(items: openArray[Lval], line: int = 0, column: int = 0): Lval =
  var values: seq[Lval] = @[]
  for item in items:
    values.add(item)
  return Lval(kind: lkList, listVal: values, line: line, column: column)

# Crea una función con sus parámetros, cuerpo y entorno capturado
proc newLambda*(params: openArray[string], body: openArray[Lval], closure: Env, name: string = "", line: int = 0, column: int = 0): Lval =
  var paramList: seq[string] = @[]
  for param in params:
    paramList.add(param)
  var bodyList: seq[Lval] = @[]
  for expr in body:
    bodyList.add(expr)
  return Lval(
    kind: lkLambda,
    params: paramList,
    body: bodyList,
    closure: closure,
    name: name,
    line: line,
    column: column
  )

# Crea una referencia a una función integrada
proc newBuiltin*(name: string, line: int = 0, column: int = 0): Lval =
  return Lval(kind: lkBuiltin, builtinName: name, line: line, column: column)

# Nombre legible del tipo de un valor, para mensajes de error
proc typeName*(value: Lval): string =
  case value.kind
  of lkNil: "nil"
  of lkBool: "bool"
  of lkInt: "int"
  of lkFloat: "float"
  of lkString: "string"
  of lkSymbol: "symbol"
  of lkList: "list"
  of lkLambda: "fn"
  of lkBuiltin: "builtin"

# Escapa los caracteres especiales de un string para mostrarlo
proc escapeString(value: string): string =
  result = ""
  for ch in value:
    case ch
    of '\n': result.add("\\n")
    of '\t': result.add("\\t")
    of '\r': result.add("\\r")
    of '\\': result.add("\\\\")
    of '"': result.add("\\\"")
    else: result.add(ch)

# Representación legible: strings entre comillas y listas entre corchetes
proc repr*(value: Lval): string =
  case value.kind
  of lkNil: "nil"
  of lkBool:
    if value.bVal: "true" else: "false"
  of lkInt: $value.iVal
  of lkFloat: $value.fVal
  of lkString: "\"" & escapeString(value.sVal) & "\""
  of lkSymbol: value.symVal
  of lkList:
    var parts: seq[string] = @[]
    for item in value.listVal:
      parts.add(repr(item))
    "[" & parts.join(", ") & "]"
  of lkLambda:
    if value.name.len > 0:
      "<fn " & value.name & ">"
    else:
      "<fn>"
  of lkBuiltin: "<builtin " & value.builtinName & ">"

# Representación para print: los strings van sin comillas
proc `$`*(value: Lval): string =
  if value.kind == lkString:
    return value.sVal
  return repr(value)

# Representación del AST en forma prefija: (fn cuadrado (x) (* x x))
proc astRepr*(value: Lval): string =
  if value.kind == lkList:
    var parts: seq[string] = @[]
    for item in value.listVal:
      parts.add(astRepr(item))
    return "(" & parts.join(" ") & ")"
  if value.kind == lkString:
    return repr(value)
  return $value
