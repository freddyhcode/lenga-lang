import std/tables
import std/strutils
import ast
import env
import errors

type
  BuiltinProc* = proc(args: seq[Lval]): Lval

var builtinTable* = initTable[string, BuiltinProc]()
var applyFunction*: proc(fn: Lval, args: seq[Lval]): Lval = nil

# Registra una función integrada por nombre
proc registerBuiltin*(name: string, fn: BuiltinProc) =
  builtinTable[name] = fn

# Indica si un valor es numérico (entero o flotante)
proc isNumber(value: Lval): bool =
  return value.kind in {lkInt, lkFloat}

# Convierte un valor numérico a float
proc toFloat(value: Lval): float =
  if value.kind == lkInt:
    return float(value.iVal)
  return value.fVal

# Exige una cantidad exacta de argumentos
proc requireArity(name: string, args: seq[Lval], expected: int) =
  if args.len != expected:
    raise newLengaError(name & ": se esperaban " & $expected & " argumentos, pero llegaron " & $args.len)

# Exige que un valor sea numérico
proc requireNumber(name: string, value: Lval) =
  if not isNumber(value):
    raise newLengaError(name & ": se esperaba un número, pero se recibió " & typeName(value))

# Exige que un valor sea una lista
proc requireList(name: string, value: Lval) =
  if value.kind != lkList:
    raise newLengaError(name & ": se esperaba una lista, pero se recibió " & typeName(value))

# Exige que un valor sea un string
proc requireString(name: string, value: Lval) =
  if value.kind != lkString:
    raise newLengaError(name & ": se esperaba un string, pero se recibió " & typeName(value))

# Exige que un valor sea booleano
proc requireBool(name: string, value: Lval) =
  if value.kind != lkBool:
    raise newLengaError(name & ": se esperaba un bool, pero se recibió " & typeName(value))

# Exige que un valor sea una función (lambda o integrada)
proc requireCallable(name: string, value: Lval) =
  if value.kind != lkLambda and value.kind != lkBuiltin:
    raise newLengaError(name & ": se esperaba una función, pero se recibió " & typeName(value))

# Compara dos valores por igualdad estructural
proc valuesEqual*(a, b: Lval): bool =
  if a == nil or b == nil:
    return a == b
  if a.kind == lkNil and b.kind == lkNil:
    return true
  if isNumber(a) and isNumber(b):
    return toFloat(a) == toFloat(b)
  if a.kind != b.kind:
    return false
  case a.kind
  of lkNil: return true
  of lkBool: return a.bVal == b.bVal
  of lkInt: return a.iVal == b.iVal
  of lkFloat: return a.fVal == b.fVal
  of lkString: return a.sVal == b.sVal
  of lkSymbol: return a.symVal == b.symVal
  of lkList:
    if a.listVal.len != b.listVal.len:
      return false
    for i in 0 ..< a.listVal.len:
      if not valuesEqual(a.listVal[i], b.listVal[i]):
        return false
    return true
  of lkLambda, lkBuiltin:
    return a == b

# Compara dos números o dos strings y devuelve -1, 0 o 1
proc compareValues(name: string, args: seq[Lval]): int =
  requireArity(name, args, 2)
  let a = args[0]
  let b = args[1]
  if isNumber(a) and isNumber(b):
    let x = toFloat(a)
    let y = toFloat(b)
    if x < y: return -1
    if x > y: return 1
    return 0
  if a.kind == lkString and b.kind == lkString:
    return cmp(a.sVal, b.sVal)
  raise newLengaError(name & ": se esperaban dos números o dos strings, pero se recibió " & typeName(a) & " y " & typeName(b))

# Suma dos números o concatena dos strings
proc builtinAdd(args: seq[Lval]): Lval =
  requireArity("+", args, 2)
  let a = args[0]
  let b = args[1]
  if a.kind == lkString and b.kind == lkString:
    return newStr(a.sVal & b.sVal)
  if isNumber(a) and isNumber(b):
    if a.kind == lkInt and b.kind == lkInt:
      return newInt(a.iVal + b.iVal)
    return newFloat(toFloat(a) + toFloat(b))
  raise newLengaError("+: se esperaban dos números o dos strings, pero se recibió " & typeName(a) & " y " & typeName(b))

# Resta dos números o niega uno (unario)
proc builtinSub(args: seq[Lval]): Lval =
  if args.len == 1:
    requireNumber("-", args[0])
    if args[0].kind == lkInt:
      return newInt(-args[0].iVal)
    return newFloat(-args[0].fVal)
  requireArity("-", args, 2)
  requireNumber("-", args[0])
  requireNumber("-", args[1])
  if args[0].kind == lkInt and args[1].kind == lkInt:
    return newInt(args[0].iVal - args[1].iVal)
  return newFloat(toFloat(args[0]) - toFloat(args[1]))

# Multiplica dos números
proc builtinMul(args: seq[Lval]): Lval =
  requireArity("*", args, 2)
  requireNumber("*", args[0])
  requireNumber("*", args[1])
  if args[0].kind == lkInt and args[1].kind == lkInt:
    return newInt(args[0].iVal * args[1].iVal)
  return newFloat(toFloat(args[0]) * toFloat(args[1]))

# Divide dos números: entera si ambos son enteros, flotante si hay un float
proc builtinDiv(args: seq[Lval]): Lval =
  requireArity("/", args, 2)
  requireNumber("/", args[0])
  requireNumber("/", args[1])
  if args[0].kind == lkInt and args[1].kind == lkInt:
    if args[1].iVal == 0:
      raise newLengaError("/: división por cero")
    return newInt(args[0].iVal div args[1].iVal)
  let divisor = toFloat(args[1])
  if divisor == 0.0:
    raise newLengaError("/: división por cero")
  return newFloat(toFloat(args[0]) / divisor)

# Calcula el resto de dos enteros
proc builtinMod(args: seq[Lval]): Lval =
  requireArity("%", args, 2)
  requireNumber("%", args[0])
  requireNumber("%", args[1])
  if args[0].kind != lkInt or args[1].kind != lkInt:
    raise newLengaError("%: se esperaban dos enteros, pero se recibió " & typeName(args[0]) & " y " & typeName(args[1]))
  if args[1].iVal == 0:
    raise newLengaError("%: división por cero")
  return newInt(args[0].iVal mod args[1].iVal)

# Compara si dos valores son iguales
proc builtinEqual(args: seq[Lval]): Lval =
  requireArity("==", args, 2)
  return newBool(valuesEqual(args[0], args[1]))

# Compara si dos valores son distintos
proc builtinNotEqual(args: seq[Lval]): Lval =
  requireArity("!=", args, 2)
  return newBool(not valuesEqual(args[0], args[1]))

# Compara si el primer valor es menor que el segundo
proc builtinLess(args: seq[Lval]): Lval =
  return newBool(compareValues("<", args) < 0)

# Compara si el primer valor es menor o igual que el segundo
proc builtinLessEqual(args: seq[Lval]): Lval =
  return newBool(compareValues("<=", args) <= 0)

# Compara si el primer valor es mayor que el segundo
proc builtinGreater(args: seq[Lval]): Lval =
  return newBool(compareValues(">", args) > 0)

# Compara si el primer valor es mayor o igual que el segundo
proc builtinGreaterEqual(args: seq[Lval]): Lval =
  return newBool(compareValues(">=", args) >= 0)

# Niega un booleano
proc builtinNot(args: seq[Lval]): Lval =
  requireArity("not", args, 1)
  requireBool("not", args[0])
  return newBool(not args[0].bVal)

# Construye una lista nueva con todos los argumentos
proc builtinList(args: seq[Lval]): Lval =
  return newList(args)

# Devuelve la cantidad de elementos de una lista
proc builtinLen(args: seq[Lval]): Lval =
  requireArity("len", args, 1)
  requireList("len", args[0])
  return newInt(int64(args[0].listVal.len))

# Indica si una lista está vacía
proc builtinIsEmpty(args: seq[Lval]): Lval =
  requireArity("is_empty", args, 1)
  requireList("is_empty", args[0])
  return newBool(args[0].listVal.len == 0)

# Devuelve el primer elemento de una lista, o nil si está vacía
proc builtinFirst(args: seq[Lval]): Lval =
  requireArity("first", args, 1)
  requireList("first", args[0])
  if args[0].listVal.len == 0:
    return newNil()
  return args[0].listVal[0]

# Devuelve una lista nueva sin el primer elemento
proc builtinRest(args: seq[Lval]): Lval =
  requireArity("rest", args, 1)
  requireList("rest", args[0])
  var items: seq[Lval] = @[]
  for i in 1 ..< args[0].listVal.len:
    items.add(args[0].listVal[i])
  return newList(items)

# Devuelve una lista nueva con el valor agregado al final
proc builtinPush(args: seq[Lval]): Lval =
  requireArity("push", args, 2)
  requireList("push", args[0])
  var items: seq[Lval] = @[]
  for item in args[0].listVal:
    items.add(item)
  items.add(args[1])
  return newList(items)

# Devuelve una lista nueva con el valor agregado al inicio
proc builtinPrepend(args: seq[Lval]): Lval =
  requireArity("prepend", args, 2)
  requireList("prepend", args[1])
  var items: seq[Lval] = @[]
  items.add(args[0])
  for item in args[1].listVal:
    items.add(item)
  return newList(items)

# Aplica una función a cada elemento de una lista y devuelve la lista nueva
proc builtinMap(args: seq[Lval]): Lval =
  requireArity("map", args, 2)
  requireCallable("map", args[0])
  requireList("map", args[1])
  if applyFunction == nil:
    raise newLengaError("map no está disponible sin el evaluador")
  var items: seq[Lval] = @[]
  for item in args[1].listVal:
    var callArgs: seq[Lval] = @[item]
    items.add(applyFunction(args[0], callArgs))
  return newList(items)

# Devuelve una lista nueva con los elementos que cumplen el predicado
proc builtinFilter(args: seq[Lval]): Lval =
  requireArity("filter", args, 2)
  requireCallable("filter", args[0])
  requireList("filter", args[1])
  if applyFunction == nil:
    raise newLengaError("filter no está disponible sin el evaluador")
  var items: seq[Lval] = @[]
  for item in args[1].listVal:
    var callArgs: seq[Lval] = @[item]
    let keep = applyFunction(args[0], callArgs)
    requireBool("filter", keep)
    if keep.bVal:
      items.add(item)
  return newList(items)

# Devuelve la longitud de un string
proc builtinStrlen(args: seq[Lval]): Lval =
  requireArity("strlen", args, 1)
  requireString("strlen", args[0])
  return newInt(int64(args[0].sVal.len))

# Convierte un valor a string
proc builtinTostr(args: seq[Lval]): Lval =
  requireArity("tostr", args, 1)
  return newStr($args[0])

# Imprime sus argumentos concatenados y termina con un salto de línea
proc builtinPrint(args: seq[Lval]): Lval =
  var text = ""
  for arg in args:
    text.add($arg)
  echo text
  return newNil()

# Muestra un prompt y lee una línea de la entrada estándar (nil al final)
proc builtinInput(args: seq[Lval]): Lval =
  requireArity("input", args, 1)
  requireString("input", args[0])
  stdout.write(args[0].sVal)
  flushFile(stdout)
  var line = ""
  if not stdin.readLine(line):
    return newNil()
  return newStr(line)

# Convierte un string a entero
proc builtinToInt(args: seq[Lval]): Lval =
  requireArity("toint", args, 1)
  requireString("toint", args[0])
  try:
    return newInt(int64(parseInt(args[0].sVal)))
  except ValueError:
    raise newLengaError("toint: no se pudo convertir '" & args[0].sVal & "' a entero")

# Convierte un string a flotante
proc builtinToFloat(args: seq[Lval]): Lval =
  requireArity("tofloat", args, 1)
  requireString("tofloat", args[0])
  try:
    return newFloat(parseFloat(args[0].sVal))
  except ValueError:
    raise newLengaError("tofloat: no se pudo convertir '" & args[0].sVal & "' a número")

# Lee el contenido completo de un archivo
proc builtinReadFile(args: seq[Lval]): Lval =
  requireArity("readfile", args, 1)
  requireString("readfile", args[0])
  try:
    return newStr(readFile(args[0].sVal))
  except CatchableError as error:
    raise newLengaError("no se pudo leer el archivo '" & args[0].sVal & "': " & error.msg)

# Escribe texto en un archivo (lo sobrescribe)
proc builtinWriteFile(args: seq[Lval]): Lval =
  requireArity("writefile", args, 2)
  requireString("writefile", args[0])
  requireString("writefile", args[1])
  try:
    writeFile(args[0].sVal, args[1].sVal)
  except CatchableError as error:
    raise newLengaError("no se pudo escribir el archivo '" & args[0].sVal & "': " & error.msg)
  return newNil()

# Registra todas las funciones integradas al cargar el módulo
proc registerCoreBuiltins() =
  registerBuiltin("+", builtinAdd)
  registerBuiltin("-", builtinSub)
  registerBuiltin("*", builtinMul)
  registerBuiltin("/", builtinDiv)
  registerBuiltin("%", builtinMod)
  registerBuiltin("==", builtinEqual)
  registerBuiltin("!=", builtinNotEqual)
  registerBuiltin("<", builtinLess)
  registerBuiltin("<=", builtinLessEqual)
  registerBuiltin(">", builtinGreater)
  registerBuiltin(">=", builtinGreaterEqual)
  registerBuiltin("not", builtinNot)
  registerBuiltin("!", builtinNot)
  registerBuiltin("list", builtinList)
  registerBuiltin("len", builtinLen)
  registerBuiltin("is_empty", builtinIsEmpty)
  registerBuiltin("first", builtinFirst)
  registerBuiltin("rest", builtinRest)
  registerBuiltin("push", builtinPush)
  registerBuiltin("prepend", builtinPrepend)
  registerBuiltin("map", builtinMap)
  registerBuiltin("filter", builtinFilter)
  registerBuiltin("strlen", builtinStrlen)
  registerBuiltin("tostr", builtinTostr)
  registerBuiltin("print", builtinPrint)
  registerBuiltin("input", builtinInput)
  registerBuiltin("toint", builtinToInt)
  registerBuiltin("tofloat", builtinToFloat)
  registerBuiltin("readfile", builtinReadFile)
  registerBuiltin("writefile", builtinWriteFile)

registerCoreBuiltins()

# Llama a una función integrada por nombre
proc callBuiltin*(name: string, args: seq[Lval]): Lval =
  if not builtinTable.hasKey(name):
    raise newLengaError("función integrada desconocida: '" & name & "'")
  return builtinTable[name](args)

# Crea el entorno global con todas las funciones integradas registradas
proc createGlobalEnv*(): Env =
  result = newEnv()
  for name in builtinTable.keys:
    define(result, name, newBuiltin(name))
