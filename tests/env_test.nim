import std/unittest
import ../src/lenga/ast
import ../src/lenga/env
import ../src/lenga/errors

suite "env":
  test "define y get en el entorno global":
    let env = newEnv()
    define(env, "x", newInt(10))
    check get(env, "x").iVal == 10

  test "lookup devuelve nil si no existe":
    let env = newEnv()
    check lookup(env, "nada") == nil

  test "get falla si el símbolo no existe":
    let env = newEnv()
    expect LengaError:
      discard get(env, "nada")

  test "child ve los bindings del padre":
    let parent = newEnv()
    define(parent, "x", newInt(10))
    let scope = child(parent)
    check get(scope, "x").iVal == 10

  test "child puede sombrear sin tocar al padre":
    let parent = newEnv()
    define(parent, "x", newInt(10))
    let scope = child(parent)
    define(scope, "x", newInt(20))
    check get(scope, "x").iVal == 20
    check get(parent, "x").iVal == 10

  test "no se puede redefinir en el mismo entorno":
    let env = newEnv()
    define(env, "x", newInt(1))
    expect LengaError:
      define(env, "x", newInt(2))
    check get(env, "x").iVal == 1