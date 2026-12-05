# Arquitectura de la solución

Diagramas de la app tal como está implementada (ENT-06, ENT-07, ENT-08). Las imágenes están en `docs/diagramas/` y sus fuentes (Graphviz y Mermaid) en `docs/diagramas/fuentes/`, para poder regenerarlas si cambia el código.

---

## 1. Arquitectura general (ENT-06)

Tres funcionalidades, cada una con sus capas. Las flechas sólidas son «usa»; las punteadas, «implementa el contrato». El dominio no depende de nada externo.

![Arquitectura general](diagramas/01-arquitectura.png)

**Cómo se inyecta**: cada pieza es un provider (`appDatabaseProvider`, `graphQLClientProvider`, `pokemonRepositoryProvider`, …). Las pantallas solo conocen los contratos; en `test/widget_test.dart` los repositorios se reemplazan por falsos con `overrideWithValue`.

---

## 2. Modelo de datos local (ENT-07)

Especies y formas separadas: lo que es igual para todas las formas va en la especie; tipos, habilidades, movimientos y juegos son de cada forma. Los textos que dependen del idioma van en tablas `…Names` con una fila por idioma (`es`, `en`).

![Modelo de datos local](diagramas/02-modelo-datos.png)

Las 28 tablas están en el diagrama, agrupadas en catálogo, detalle, datos del usuario y sincronización. `SyncMetadata` guarda el estado, la última vez exitosa y el offset por recurso (`pokemon_catalog` y `pokemon_detail:<id>`).

**Claves (PS-05)**: siempre el `id` de PokeAPI, salvo en las tablas de la trivia, que usan `autoIncrement` porque las partidas no existen en la API.

---

## 3. Flujo de un dato con y sin Internet (ENT-08)

Ejemplo: abrir el detalle de un Pokémon. La lista, los favoritos y la trivia siguen el mismo patrón.

![Flujo de un dato con y sin Internet](diagramas/03-flujo-dato.png)

---

## 4. Sincronización del catálogo

![Sincronización del catálogo](diagramas/04-sincronizacion.png)

---

## 5. Estados de conectividad y sincronización

Son dos dimensiones separadas: el monitor (`ConnectionStatus`) y el sync (`CatalogSyncState.isSyncing`). El indicador las combina: *Sincronizando* tiene prioridad visual, y debajo sigue el estado real del servicio.

![Estados de conectividad y sincronización](diagramas/05-estados-conexion.png)
