import ../src/lenga/lexer
import ../src/lenga/ast
import ../src/lenga/parser
import ../src/lenga/env
import ../src/lenga/builtins
import ../src/lenga/eval

proc run(source: string, env: Env): Lval =
  return evalProgram(parseProgram(tokenize(source)), env)

proc debugEval*() =
  echo "Debug eval:"
  echo ""

  let env = createGlobalEnv()

  let basic = "(let x: 6) (print \"Resultado: \" (x * 7))"
  echo "  source: ", basic
  discard run(basic, env)
  echo "  x = ", lookup(env, "x")
  echo ""

  let factorial = "(fn factorial (n) (if (n <= 1) 1 (n * (factorial (n - 1)))))"
  echo "  source: ", factorial
  discard run(factorial, env)
  echo "  (factorial 5) = ", run("(factorial 5)", env)
  echo ""

  let closure = "(let crear: (fn (factor) (fn (x) (x * factor)))) (let doble: (crear 2)) (doble 21)"
  echo "  source: ", closure
  echo "  resultado = ", run(closure, env)
  echo ""

  let control = "(let estado: \"activo\") (match estado [\"activo\": \"en línea\"] [else: \"desconocido\"])"
  echo "  source: ", control
  echo "  resultado = ", run(control, env)
  echo ""

  let loop = "(for [nombre in [\"Ana\", \"Diana\"]] (print \"Hola, \" nombre \"!\"))"
  echo "  source: ", loop
  discard run(loop, env)
  echo ""

  let library = "(let numeros: [1, 2, 3, 4, 5]) (print (map (fn (x) (x * 2)) numeros)) (print (filter (fn (x) (x > 3)) numeros))"
  echo "  source: ", library
  discard run(library, env)
