import std/tables
import ast
import errors

# Crea un entornovacio con un padre opcional
proc newEnv*(parent: Env = nil): Env =
  return Env(parent: parent, values: initTable[string, Lval]())

# Crea un entorno hijo que hereda del padre
proc child*(env: Env): Env =
  return newEnv(env)

# Define un binding inmutable en el entorno actual
proc define*(env: Env, name: string, value: Lval) =
  if env.values.hasKey(name):
    raise newLengaError("no se puede redefinir '" & name & "': los bindings son inmutables")
  env.values[name] = value

# Busca un nombre  en el entorno y sus padres: devuelve nil si no existe
proc lookup*(env: Env, name: string): Lval =
  var current = env
  while current != nil:
    if current.values.hasKey(name):
      return current.values[name]
    current = current.parent
  return nil 
      
# Busca un nombre olenza un error si no esta definido
proc get*(env: Env, name: string): Lval =
  let value = lookup(env, name)
  if value == nil:
    raise newLengaError("simbolo no definido: '" & name & "'")
  return value
     