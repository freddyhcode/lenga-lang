# Lenga

Lenga es un pequeño lenguaje de programación funcional, minimalista e inmutable
escrito en Nim. Es un Lisp con sintaxis propia: todo es una expresión, las listas
son inmutables y las funciones son valores de primera clase.

Su extensión es `.len` y el repositorio del proyecto es
[github.com/freddyhcode/lenga-lang](https://github.com/freddyhcode/lenga-lang).

> **Nota del desarrollador:** Lenga es un lenguaje de práctica, creado para
> experimentar con el diseño de un Lisp minimalista de sintaxis propia. Su
> objetivo es didáctico y exploratorio: no está pensado para seguir creciendo ni
> para usarse en producción. La idea es jugar con la gramática, la semántica y
> las distintas formas de expresar un mismo programa sin las ataduras de un
> lenguaje real. Por eso su alcance queda deliberadamente pequeño y congelado en
> esta versión.

## Estado

Versión en desarrollo (`0.1.0-dev`). El intérprete ya ejecuta programas `.len`,
tiene CLI y REPL interactivo; las secciones de uso y REPL muestran salidas
reales de consola.

- [x] Tokens y lexer
- [x] AST y parser
- [x] Entorno, evaluador y closures
- [x] Biblioteca estándar
- [x] CLI y REPL
- [x] Ejemplos y pruebas de aceptación

## Sintaxis

La gramática formal (EBNF) y las notas de semántica están en
[doc/grammar.md](doc/grammar.md).

### Comentarios

Los comentarios empiezan con `;` y llegan hasta el final de la línea:

```lisp
; Esto es un comentario
(print "hola")  ; también vale al final de una línea
```

### Valores y variables

```lisp
(let nombre: "Lenga")
(let activo: true)
(let nada: nil)
(let entero: 42)
(let decimal: 3.14)
(let lista: [1, 2, 3])
(let vacia: [])
```

Los valores son `nil`, booleanos (`true` y `false`), enteros de 64 bits,
flotantes de doble precisión, strings, listas inmutables y funciones. Los
bindings creados con `let` son inmutables: no se reasignan.

Los strings usan comillas dobles y aceptan `\n`, `\t`, `\r`, `\\` y `\"`:

```lisp
(let saludo: "Hola,\n\"Lenga\"")
```

### Operadores

De menor a mayor precedencia:

```text
||  or
&&  and
==  !=  <  <=  >  >=
+  -
*  /  %
!  not  - (unario)
```

`+` suma números o concatena dos strings. `int / int` es división entera; si hay
un flotante, el resultado es flotante. `%` es el resto entre enteros. Los
operadores infijos se escriben dentro de paréntesis:

```lisp
(print (10 + 5))              ; 15
(print (10 + 5 * 2))          ; 20
(print ("Hola, " + "Lenga"))  ; Hola, Lenga
(print (7 / 2))               ; 3
(print (7.0 / 2))             ; 3.5
(print (10 % 3))              ; 1
(print ((3 > 2) && (4 != 5))) ; true
```

### Bindings locales

`let` también acepta una lista de bindings entre corchetes, que solo existen
dentro de las expresiones que vienen después:

```lisp
(let area: (let [base: 10, altura: 5]
  ((base * altura) / 2)))

(print area)  ; 25
```

Los bindings entre corchetes se evalúan en orden, así que uno puede usar los
anteriores:

```lisp
(let [a: 10, b: (a + 5)]
  (print b))  ; 15
```

### Control de flujo

```lisp
(let edad: 20)
(if (edad >= 18)
    (print "Acceso concedido")
    (print "Acceso denegado"))
```

`if` sin rama falsa devuelve `nil` cuando la condición es `false`. Las
condiciones deben ser `bool`.

`match` compara un valor con varios patrones y usa `else` como caso por defecto:

```lisp
(let estado: "activo")
(let mensaje: (match estado
  ["activo": "El usuario está en línea"]
  ["inactivo": "El usuario está desconectado"]
  [else: "Estado desconocido"]))

(print mensaje)  ; El usuario está en línea
```

`do` evalúa varias expresiones en orden y devuelve la última. Los `let` que
contiene solo viven dentro del bloque:

```lisp
(do
  (let a: 10)
  (let b: 20)
  (print (a + b)))  ; 30
```

### Iteración

```lisp
(let usuarios: ["Ana", "Carlos", "Diana"])

(for [nombre in usuarios]
  (print "Hola, " nombre "!"))
```

`for` recorre una lista, crea un binding inmutable por iteración y devuelve
`nil`.

### Funciones y closures

```lisp
(fn cuadrado (x)
  (x * x))

(let suma: (fn (x, y) (x + y)))

(print (cuadrado 6))  ; 36
(print (suma 10 20))  ; 30
```

`(fn nombre (args) ...)` define la función en el scope actual y devuelve la
función. `(fn (args) ...)` crea una función anónima. Las funciones pueden tener
varias expresiones en el cuerpo y devuelven la última. Las closures capturan su
entorno léxico:

```lisp
(fn multiplicador (factor)
  (fn (n)
    (n * factor)))

(let duplicar: (multiplicador 2))
(let triplicar: (multiplicador 3))

(print (duplicar 5))  ; 10
(print (triplicar 5)) ; 15
```

Las funciones pueden llamarse a sí mismas para iterar:

```lisp
(fn factorial (n)
  (if (n <= 1)
      1
      (n * (factorial (n - 1)))))

(print (factorial 5))  ; 120
```

### Listas inmutables

```lisp
(let numeros: [1, 2, 3])

(let extendida: (push numeros 4))
(let conCero: (prepend 0 numeros))

(print numeros)   ; [1, 2, 3]
(print extendida) ; [1, 2, 3, 4]
(print conCero)   ; [0, 1, 2, 3]
```

Las operaciones sobre listas siempre retornan una lista nueva: la original
queda intacta.

## Biblioteca estándar

La biblioteca es mínima y está disponible en el entorno global:

- `print(...)`: escribe sus argumentos concatenados y termina con un salto de
  línea. Devuelve `nil`.
- `strlen(texto)`: largo de un string.
- `tostr(valor)`: convierte un valor a string.
- `input(prompt)`: escribe el prompt sin salto de línea, lee una línea de la
  entrada estándar y la devuelve como string (sin el salto de línea). Devuelve
  `nil` al final de la entrada.
- `toint(texto)`: convierte un string a entero; error si no es un entero válido.
- `tofloat(texto)`: convierte un string a flotante; error si no es un número
  válido.
- `readfile(ruta)`: lee el contenido completo de un archivo.
- `writefile(ruta, texto)`: escribe texto en un archivo.
- `first(lista)`: primer elemento; `nil` si está vacía.
- `rest(lista)`: nueva lista sin el primer elemento.
- `push(lista, valor)`: nueva lista con el valor al final.
- `prepend(valor, lista)`: nueva lista con el valor al inicio.
- `len(lista)`: cantidad de elementos.
- `is_empty(lista)`: `true` si la lista está vacía.
- `map(funcion, lista)`: nueva lista con el resultado de aplicar la función a
  cada elemento.
- `filter(funcion, lista)`: nueva lista con los elementos que cumplen el
  predicado.

```lisp
(let numeros: [1, 2, 3, 4, 5])

(print (map (fn (x) (x * 2)) numeros))    ; [2, 4, 6, 8, 10]
(print (filter (fn (x) (x > 3)) numeros)) ; [4, 5]
(print (len numeros))                     ; 5
(print (strlen "Lenga"))                  ; 5
```

## Uso

```console
$ nimble release
$ lenga --version
lenga Versión 0.1.0-dev [windows: amd64]
Compilado: 2026-12-27
Copyright (c) 2026 freddyhcode

Un pequeño lenguaje funcional e inmutable escrito en Nim.
$ lenga -e "(print (2 + 3))"
5
$ lenga -e "(10 + 5 * 2)" --ast
(+ 10 (* 5 2))
$ lenga -e "(print (2 + 3))" --check
Sintaxis válida.
$ lenga archivo.len
$ lenga archivo.len --tokens
$ lenga archivo.len --ast
$ lenga archivo.len --check
$ lenga --help
```

En Windows el binario queda en `bin\lenga.exe`. Los flags `--tokens`, `--ast`
y `--check` también se pueden combinar con `-e`. Ejemplo real de `--tokens`:

```console
$ lenga -e "(let x: 10)" --tokens
Token(kind: tkLParen, value: "(", line: 1, column: 1)
Token(kind: tkLet, value: "let", line: 1, column: 2)
Token(kind: tkSymbol, value: "x", line: 1, column: 6)
Token(kind: tkColon, value: ":", line: 1, column: 7)
Token(kind: tkInt, value: "10", line: 1, column: 9)
Token(kind: tkRParen, value: ")", line: 1, column: 11)
```

## REPL

```console
$ lenga
Lenga 0.1.0-dev — escribe (exit) o pulsa Ctrl+C para salir
lenga> (let x: 6)
6
lenga> (x * 7)
42
lenga> (print "Hola, " "Lenga")
Hola, Lenga
lenga> (exit)
```

Entra con el prompt `lenga>`, que se repite también en las líneas de
continuación cuando una expresión queda abierta:

```console
lenga> (do
lenga>   (let a: 10)
lenga>   (a + 5))
15
```

Para salir: `(exit)` o Ctrl+C (en Unix, también Ctrl+D o fin de entrada). El
REPL imprime el valor de cada expresión que no sea `nil`.

## Ejemplos

El ejemplo incluido es la calculadora de consola
[`examples/calculadora.len`](examples/calculadora.len). Se ejecuta con:

```bash
lenga examples/calculadora.len
```

Pide una opción (`1` sumar, `2` restar, `3` multiplicar, `4` dividir, `0`
salir) y luego dos números:

```console
$ lenga examples/calculadora.len

--- Calculadora Lenga ---
1) Sumar
2) Restar
3) Multiplicar
4) Dividir
0) Salir
Elige una opción: 1
Primer número: 6
Segundo número: 7
Resultado: 13.0

--- Calculadora Lenga ---
1) Sumar
2) Restar
3) Multiplicar
4) Dividir
0) Salir
Elige una opción: 0
Hasta luego.
```

## Tests

```bash
nimble test
```

La salida real de consola de `nimble test` está en
[doc/testing.md](doc/testing.md). La gramática y la semántica están en
[doc/grammar.md](doc/grammar.md).

## Licencia

MIT.
