import std/tables
import ast
import env
import errors
import builtins

proc eval*(node: Lval, env: Env): Lval
proc apply*(fn: Lval, args: seq[Lval]): Lval

# Evalúa una secuencia de expresiones y devuelve el valor de la última
proc evalSequence(nodes: seq[Lval], env: Env): Lval =
  result = newNil()
  for node in nodes:
    result = eval(node, env)

# Evalúa un binding simple o estructurado de 'let'
proc evalLet(node: Lval, env: Env): Lval =
  if node.listVal.len < 3:
    raise newLengaError("'let' necesita un nombre y un valor", node.line, node.column)

  let target = node.listVal[1]

  if target.kind == lkList:
    let scope = child(env)
    for binding in target.listVal:
      if binding.kind != lkList or binding.listVal.len != 2 or binding.listVal[0].kind != lkSymbol:
        raise newLengaError("cada binding de 'let' debe tener la forma [nombre: valor]", binding.line, binding.column)
      let name = binding.listVal[0]
      if scope.values.hasKey(name.symVal):
        raise newLengaError("no se puede redefinir '" & name.symVal & "': los bindings son inmutables", name.line, name.column)
      let value = eval(binding.listVal[1], scope)
      define(scope, name.symVal, value)
    return evalSequence(node.listVal[2 .. ^1], scope)

  if target.kind != lkSymbol:
    raise newLengaError("'let' esperaba un nombre, pero recibió " & typeName(target), target.line, target.column)
  if node.listVal.len != 3:
    raise newLengaError("'let' simple esperaba un solo valor", node.line, node.column)

  if env.values.hasKey(target.symVal):
    raise newLengaError("no se puede redefinir '" & target.symVal & "': los bindings son inmutables", target.line, target.column)

  let value = eval(node.listVal[2], env)
  define(env, target.symVal, value)
  return value

# Evalúa una función: (fn (params) cuerpo...) o (fn nombre (params) cuerpo...)
proc evalFn(node: Lval, env: Env): Lval =
  var index = 1
  var name = ""

  if index < node.listVal.len and node.listVal[index].kind == lkSymbol:
    name = node.listVal[index].symVal
    index += 1

  if index >= node.listVal.len or node.listVal[index].kind != lkList:
    raise newLengaError("'fn' esperaba una lista de parámetros", node.line, node.column)

  var params: seq[string] = @[]
  for param in node.listVal[index].listVal:
    if param.kind != lkSymbol:
      raise newLengaError("'fn' esperaba nombres de parámetros", param.line, param.column)
    if param.symVal in params:
      raise newLengaError("parámetro duplicado: '" & param.symVal & "'", param.line, param.column)
    params.add(param.symVal)
  index += 1

  if index >= node.listVal.len:
    raise newLengaError("'fn' necesita al menos una expresión de cuerpo", node.line, node.column)

  var body: seq[Lval] = @[]
  while index < node.listVal.len:
    body.add(node.listVal[index])
    index += 1

  let fn = newLambda(params, body, env, name, node.line, node.column)
  if name.len > 0:
    if env.values.hasKey(name):
      raise newLengaError("no se puede redefinir '" & name & "': los bindings son inmutables", node.line, node.column)
    define(env, name, fn)

  return fn

# Evalúa un condicional: (if condición entonces sino?)
proc evalIf(node: Lval, env: Env): Lval =
  if node.listVal.len < 3 or node.listVal.len > 4:
    raise newLengaError("'if' esperaba una condición y una o dos ramas", node.line, node.column)

  let condition = eval(node.listVal[1], env)
  if condition.kind != lkBool:
    raise newLengaError("la condición de 'if' debe ser bool, pero se recibió " & typeName(condition), node.listVal[1].line, node.listVal[1].column)

  if condition.bVal:
    return eval(node.listVal[2], env)
  if node.listVal.len == 4:
    return eval(node.listVal[3], env)
  return newNil()

# Evalúa un bloque secuencial en un entorno hijo
proc evalDo(node: Lval, env: Env): Lval =
  if node.listVal.len < 2:
    raise newLengaError("'do' necesita al menos una expresión", node.line, node.column)
  let scope = child(env)
  return evalSequence(node.listVal[1 .. ^1], scope)

# Evalúa una expresión en un entorno y devuelve su valor
proc eval*(node: Lval, env: Env): Lval =
  case node.kind
  of lkNil, lkBool, lkInt, lkFloat, lkString:
    return node

  of lkSymbol:
    let value = lookup(env, node.symVal)
    if value == nil:
      raise newLengaError("símbolo no definido: '" & node.symVal & "'", node.line, node.column)
    return value

  of lkList:
    if node.listVal.len == 0:
      raise newLengaError("no se puede evaluar una lista vacía", node.line, node.column)

    let head = node.listVal[0]
    if head.kind == lkSymbol:
      case head.symVal
      of "let": return evalLet(node, env)
      of "fn": return evalFn(node, env)
      of "if": return evalIf(node, env)
      of "do": return evalDo(node, env)
      else: discard

    let fn = eval(head, env)
    if fn.kind != lkBuiltin and fn.kind != lkLambda:
      raise newLengaError("no se puede llamar a un valor de tipo " & typeName(fn), head.line, head.column)

    var args: seq[Lval] = @[]
    for i in 1 ..< node.listVal.len:
      args.add(eval(node.listVal[i], env))
    return apply(fn, args)

  of lkLambda, lkBuiltin:
    return node

# Llama a una función con sus argumentos ya evaluados
proc apply*(fn: Lval, args: seq[Lval]): Lval =
  if fn == nil:
    raise newLengaError("no se puede llamar a un valor nulo")
  case fn.kind
  of lkBuiltin:
    return callBuiltin(fn.builtinName, args)
  of lkLambda:
    if args.len != fn.params.len:
      raise newLengaError("la función esperaba " & $fn.params.len & " argumentos, pero llegaron " & $args.len, fn.line, fn.column)
    let local = child(fn.closure)
    for i in 0 ..< fn.params.len:
      define(local, fn.params[i], args[i])
    return evalSequence(fn.body, local)
  else:
    raise newLengaError("no se puede llamar a un valor de tipo " & typeName(fn))

# Evalúa todas las expresiones de un programa y devuelve el valor de la última
proc evalProgram*(nodes: seq[Lval], env: Env): Lval =
  return evalSequence(nodes, env)
