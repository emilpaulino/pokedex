# ADR-003: Fuente de los datos según la conexión

## Contexto

La aplicación debe seguir un modelo Offline-First con comportamiento Online-Preferred
(P-02). En clase, el profesor aclaró cómo debe funcionar en este proyecto: cuando hay
Internet, los datos se leen de la API y se guardan en la base de datos; cuando no hay
Internet, se leen de la base de datos.

Además, PokeAPI permite 100 peticiones por hora, el catálogo tiene 1.025 Pokémon y la
aplicación debe seguir funcionando sin conexión y también cuando la API falla con la red
activa (OF-04, OF-05, PA-08).

## Decisión

- **Con Internet**, la lista se pide a PokeAPI por páginas de 50 (`limit` y `offset`, solo
  las formas normales). Cada página se guarda en Drift y la pantalla muestra lo que
  respondió la API.
- **Sin Internet, o si la API falla** (tiempo agotado, error del servidor o límite de
  peticiones), la lista se lee de Drift.
- **La fuente la decide el repositorio** (`getPokemonPage`). Recibe una función `isOnline`
  que lee el monitor de conexión en el momento de cada petición. La pantalla no sabe de
  dónde vienen los datos y los widgets reciben entidades `Pokemon`, nunca respuestas
  GraphQL (OF-17, OF-18).
- **El controller de la lista decide cuándo pedir**: al abrir, al llegar al final de la
  lista, al deslizar hacia abajo y cada vez que la conexión pasa de «en línea» a «no en
  línea» o al revés.
- Si la API falla con Internet, se muestra Drift en esa misma petición, sin reintentos, y
  el monitor vuelve a comprobar para que el indicador muestre «Sin servicio».
- El sync del catálogo en segundo plano (al abrir, al reconectar y cada 10 minutos) se
  mantiene: guarda en Drift todas las formas y restaura los datos alterados (OF-19 a
  OF-21), para que todo esté disponible sin Internet.

## Alternativas consideradas

- **La pantalla siempre lee de Drift y la API solo actualiza Drift.** Era la
  implementación anterior. Se reemplazó por la aclaración del profesor.
- **Que la pantalla decida de dónde leer:** pondría la regla en la presentación y habría
  que repetirla en cada pantalla (detalle, búsqueda).
- **Reintentar con backoff cada página de la lista:** el usuario esperaría más de 14
  segundos sin ver nada. Los reintentos se quedan en el sync en segundo plano.
- **Descargar todo el catálogo antes de mostrarlo:** varias peticiones y varios segundos
  de espera antes de ver la primera tarjeta.

## Consecuencias

### Ventajas

- Con Internet, lo que se ve es lo que acaba de responder PokeAPI.
- Lo que llega de la API queda guardado: sin Internet la aplicación sigue funcionando,
  también después de reiniciar.
- Una sola clase decide la fuente; la búsqueda, los filtros y el detalle seguirán la
  misma regla.
- Si la API se cae con la red activa, la pantalla no se queda vacía.

### Desventajas

- Con Internet, cada página es una petición: recorrer toda la lista son 21 peticiones,
  que se suman a las del sync (hasta 42 por hora). Si se acercan al límite de 100, hay que
  subir el intervalo del sync.
- La búsqueda y los filtros se escribirán dos veces: en GraphQL para la API y en SQL
  para Drift.
- Al cambiar la conexión, la lista se vuelve a cargar desde la primera página.