import std/tables
import ast
import env
import errors
import builtins

proc eval*(node: Lval, env: Env): Lval
proc apply*(fn: Lval, args: seq[Lval]): Lval

# Evalúa un binding simple: (let nombre valor)
proc evalLet(node: Lval, env: Env): Lval =
  if node.listVal.len < 3:
    raise newLengaError("'let' necesita un nombre y un valor", node.line, node.column)

  let target = node.listVal[1]
  if target.kind == lkList:
    raise newLengaError("'let' estructurado aún no está disponible", node.line, node.column)
  if target.kind != lkSymbol:
    raise newLengaError("'let' esperaba un nombre, pero recibió " & typeName(target), target.line, target.column)
  if node.listVal.len != 3:
    raise newLengaError("'let' simple esperaba un solo valor", node.line, node.column)

  if env.values.hasKey(target.symVal):
    raise newLengaError("no se puede redefinir '" & target.symVal & "': los bindings son inmutables", target.line, target.column)

  let value = eval(node.listVal[2], env)
  define(env, target.symVal, value)
  return value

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
    if head.kind == lkSymbol and head.symVal == "let":
      return evalLet(node, env)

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
    raise newLengaError("llamar a una función lambda aún no está disponible")
  else:
    raise newLengaError("no se puede llamar a un valor de tipo " & typeName(fn))

# Evalúa todas las expresiones de un programa y devuelve el valor de la última
proc evalProgram*(nodes: seq[Lval], env: Env): Lval =
  result = newNil()
  for node in nodes:
    result = eval(node, env)
