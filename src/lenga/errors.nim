type 
  LengaError* = object of CatchableError
    line*: int
    column*: int

# Crea un error con su posición
proc newLengaError*(message: string, line: int = 0, column: int = 0): ref LengaError =
  result = newException(LengaError, message)
  result.line = line
  result.column = column

# Formatea el error
proc formatError*(error: ref LengaError): string =
  if error.line > 0:
    return "Error en linea " & $error.line & ", columna " & $error.column & ": " & error.msg
  return "Error: " & error.msg
