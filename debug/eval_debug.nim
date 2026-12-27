import ../src/lenga/lexer
import ../src/lenga/ast
import ../src/lenga/parser
import ../src/lenga/env
import ../src/lenga/builtins
import ../src/lenga/eval

proc debugEval*() =
  echo "Debug eval:"
  echo ""

  let env = createGlobalEnv()
  let source = "(let x: 6) (print \"Resultado: \" (x * 7))"
  echo "  source: ", source
  echo ""

  let program = parseProgram(tokenize(source))
  discard evalProgram(program, env)

  echo "  x = ", lookup(env, "x")
