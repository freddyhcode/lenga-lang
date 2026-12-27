import std/strutils
import ../lenga/version
import ../lenga/errors
import ../lenga/lexer
import ../lenga/ast
import ../lenga/parser
import ../lenga/builtins
import ../lenga/eval

# Indica si el código acumulado ya se puede evaluar sin pedir más líneas
proc isComplete*(source: string): bool =
  var parens = 0
  var brackets = 0
  var inString = false
  var escaped = false
  var inComment = false

  for ch in source:
    if inComment:
      if ch == '\n':
        inComment = false
      continue
    if inString:
      if escaped:
        escaped = false
      elif ch == '\\':
        escaped = true
      elif ch == '"':
        inString = false
      continue
    case ch
    of ';': inComment = true
    of '"': inString = true
    of '(': inc parens
    of ')': dec parens
    of '[': inc brackets
    of ']': dec brackets
    else: discard

  if inString:
    return true
  return parens <= 0 and brackets <= 0

# Inicia el REPL interactivo de Lenga
proc runRepl*() =
  echo "Lenga " & LengaVersion & " — escribe (exit) o pulsa Ctrl+D para salir"

  let env = createGlobalEnv()
  var buffer = ""
  var continuation = false

  while true:
    stdout.write(if continuation: "... " else: "lenga> ")
    flushFile(stdout)

    var line = ""
    if not stdin.readLine(line):
      echo ""
      break

    if buffer.len > 0:
      buffer.add("\n")
    buffer.add(line)

    if buffer.strip().len == 0:
      buffer = ""
      continuation = false
      continue

    if not isComplete(buffer):
      continuation = true
      continue

    let input = buffer.strip()
    buffer = ""
    continuation = false

    if input == "(exit)":
      break

    try:
      let program = parseProgram(lexer.tokenize(input))
      for expression in program:
        let value = eval(expression, env)
        if value.kind != lkNil:
          echo $value
    except LengaError as error:
      echo formatError(error)
