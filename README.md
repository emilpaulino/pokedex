# Pokédex Offline-First

Pokédex hecha en **Flutter** que consume el servicio **GraphQL de PokeAPI**, con **Clean Architecture** y el modelo **Offline-First + Online-Preferred**: con Internet los datos se piden a la API y se guardan en una base de datos local (Drift); sin Internet, o si la API falla, se leen de esa base. La app funciona igual con y sin conexión, también después de cerrarla y volver a abrirla.

---

## 1. Descripción del proyecto

**Catálogo**
- Lista de Pokémon con número, nombre oficial, imagen y tipos; paginada e infinita.
- Búsqueda por nombre o número con *debounce* de 500 ms.
- Filtros por tipo y generación; orden por número, nombre o total de estadísticas. La búsqueda, los filtros y el orden se recuerdan entre sesiones.
- Aviso de catálogo incompleto cuando sin Internet solo hay una parte descargada.
- Diseño responsivo: 1 columna en teléfono, 2 o más en tablet u horizontal.

**Detalle**
- Identidad, imagen oficial (sprite de respaldo) y versión *shiny*.
- Estadísticas con barra, valor y porcentaje, y el total.
- Habilidades con «Oculta» y su descripción del juego (máximo 160 caracteres).
- Altura, peso y grupos huevo.
- Selector de formas (regionales, Mega, Gigamax) que cambia imagen, tipos, estadísticas y movimientos.
- Evoluciones con ramas y su condición principal («No evoluciona» si no tiene).
- Debilidades y resistencias (×4, ×2, ×0.5, ×0.25, ×0).
- Juegos en que aparece.
- Movimientos por juego, con filtro por método (nivel, MT, tutor, huevo) y orden por nivel o nombre, en una lista virtualizada.
- Animación *Hero* desde la lista, favorito animado y **Pokémon Card** para compartir como imagen.

**Favoritos**: marcar y desmarcar con animación, pestaña propia, actualización inmediata en todas las vistas y disponibles sin Internet con su detalle.

**Trivia «¿Quién es este Pokémon?»**: silueta, 4 opciones, tiempo por pregunta, puntuación, ranking, logros, funcionamiento sin Internet y español/inglés.

**Indicador global de conectividad** en todas las pantallas: *En línea*, *Sin conexión*, *Sin servicio*, *Sincronizando* y *Verificando*. Al tocarlo muestra de dónde vienen los datos y cuándo se actualizaron.

---

## 2. Requisitos de ejecución

| Requisito | Versión |
|---|---|
| Flutter | Estable 3.47 o superior, con Dart SDK `^3.13.5` |
| Android | Emulador o teléfono con Android 6.0 (API 23) o superior |
| iOS | Simulador o iPhone |
| Internet | La primera vez, para descargar datos. Después es opcional |

---

## 3. Instrucciones de instalación

```bash
# 1. Clonar el repositorio
git clone https://github.com/emilpaulino/pokedex.git
cd pokedex

# 2. Descargar las dependencias (también genera las traducciones de lib/l10n)
flutter pub get

# 3. Generar el código de Drift (archivos *.g.dart)
dart run build_runner build

# 4. Ejecutar
flutter run
```

El esquema de la base no tiene migraciones (`schemaVersion` 1): si se cambia una tabla durante el desarrollo, hay que desinstalar la app para que Drift cree el esquema nuevo.

---

## 4. Tecnologías utilizadas y su justificación

| Paquete | Para qué se usa | Por qué |
|---|---|---|
| `flutter_riverpod` | Gestión de estado e inyección de dependencias | Cada pieza (base de datos, cliente, repositorios) se crea una vez y se inyecta con providers; en las pruebas se reemplazan por falsos. `AsyncNotifier`, `FutureProvider.family` y `autoDispose` modelan carga, éxito y error sin código extra. |
| `drift` + `drift_flutter` | Base de datos local (SQLite) | Tablas relacionadas, claves foráneas, índices, transacciones, *upsert* y consultas reactivas (`watch()`). `drift_flutter` abre la base en un isolate de fondo. Ver [ADR-001](docs/adr/001-drift-persistencia-local.md). |
| `graphql` | Cliente de PokeAPI | Variables, fragmentos y errores diferenciados (red, HTTP, GraphQL). Se usa sin caché: la única persistencia es Drift. |
| `connectivity_plus` | Saber cuándo cambia la red | Dispara una comprobación real de PokeAPI en cuanto cambia la red. |
| `cached_network_image` + `flutter_cache_manager` | Imágenes guardadas en el teléfono | Cada imagen se descarga al verse por primera vez y después se muestra sin Internet. Caché propia acotada. Ver [ADR-002](docs/adr/002-imagenes-cache-bajo-demanda.md). |
| `share_plus` | Compartir la Pokémon Card | Abre el menú de compartir del sistema con la imagen generada. |
| `flutter_localizations` + `intl` | Español e inglés | Traducciones con archivos `.arb` y la clase generada `AppLocalizations` (RF-TRV-06). |
| `drift_dev` + `build_runner` | Generar el código de Drift | Solo en desarrollo. |
| `flutter_lints` | Reglas de análisis | Las usa `flutter analyze`. Solo en desarrollo. |

---

## 5. Arquitectura

**Clean Architecture por funcionalidades** (`pokemon`, `favorites`, `trivia`), cada una con tres capas. Las dependencias apuntan hacia el dominio. Todos los diagramas, explicados, en [docs/arquitectura.md](docs/arquitectura.md).

![Arquitectura general](docs/diagramas/01-arquitectura.png)

```
PRESENTATION  páginas · widgets · providers y controllers (Riverpod)
      │ usa el contrato
DOMAIN        entidades · contratos de repositorio · reglas puras (casos de uso)
      ▲ implementa el contrato
DATA          repositorios · data sources remoto (GraphQL) y local (Drift) · DTOs · mappers · sync
```

**Reglas que se cumplen**
- Los widgets reciben entidades del dominio; nunca DTOs ni respuestas GraphQL.
- El dominio no importa Flutter, Drift ni GraphQL.
- **El repositorio decide de dónde vienen los datos** (ADR-003). Recibe una función `isOnline` que lee el monitor de conexión en el momento de cada petición.
- Las reglas de negocio son funciones puras del dominio: `calculateMatchups` (debilidades) y `trivia_rules.dart` (puntos, preguntas y logros).
- Los errores técnicos se traducen a fallos del dominio; la app nunca muestra el texto de error del servidor.

| Error técnico (data) | Fallo (dominio) | Cuándo pasa |
|---|---|---|
| `NetworkException` | `NetworkFailure` | No se pudo llegar al servidor |
| `RequestTimeoutException` | `TimeoutFailure` | La petición tardó más de 30 s |
| `RateLimitException` | `RateLimitFailure` | Demasiadas consultas (HTTP 429) |
| `ServerException` | `ServerFailure` | Error HTTP, errores GraphQL o respuesta inválida (también parcial) |
| `CacheException` | `CacheFailure` | Falló la base de datos local |

---

## 6. Estructura del proyecto

```
lib/
├── main.dart                 → crea el ProviderContainer y restaura búsqueda y filtros
├── app/                      → app.dart (tema, idiomas), home_page.dart (barra inferior), theme.dart, indicador
├── core/                     → solo lo compartido por todas las funcionalidades
│   ├── cache/                → caché de imágenes
│   ├── connectivity/         → monitor de conexión y comprobación de PokeAPI
│   ├── database/             → tablas y base de datos (Drift)
│   ├── error/                → excepciones, fallos y traducción entre ellos
│   ├── l10n/                 → idioma de la app y textos por idioma (LocalizedText)
│   ├── network/              → cliente GraphQL y simulación de API caída
│   └── sync/                 → estados y política de reintentos
├── features/
│   ├── pokemon/              → catálogo, detalle, formas, movimientos, sync del catálogo
│   │   ├── domain/           → entities · repositories · usecases (calculate_matchups)
│   │   ├── data/             → datasources · dtos · mappers · repositories · sync
│   │   └── presentation/     → pages · providers · widgets · utils
│   ├── favorites/            → domain · data · presentation
│   └── trivia/               → domain (reglas, logros) · data · presentation
└── l10n/                     → app_es.arb, app_en.arb (y el código generado)
docs/
├── arquitectura.md           → los diagramas explicados
├── diagramas/                → imágenes de los diagramas y sus fuentes
├── adr/                      → decisiones de arquitectura
└── capturas/                 → capturas de pantalla
```

---

## 7. Estrategia Offline-First

**Regla de la fuente de datos** (aclarada por el profesor, [ADR-003](docs/adr/003-fuente-segun-conexion.md)):

| Situación | De dónde se leen los datos | Qué pasa con la base |
|---|---|---|
| Con Internet y la API responde | PokeAPI | Lo que llega se guarda (upsert en una transacción) |
| Sin Internet | Drift | — |
| Con Internet pero la API falla (tiempo agotado, error del servidor, límite de peticiones) | Drift, en esa misma petición | No se toca: una respuesta fallida nunca borra datos válidos |

![Flujo de un dato con y sin Internet](docs/diagramas/03-flujo-dato.png)

Se aplica en la lista, el detalle (con sus formas, evoluciones, debilidades, juegos y movimientos), los favoritos y la trivia. La consola lo muestra: `[Lista] Página con offset 0 desde la API`, `[Detalle] Pokémon 6 desde la base de datos`.

**Qué se descarga y cuándo (PS-02)**
- **Catálogo** (las 1.351 formas con tipos, habilidades y nombres de formas): en segundo plano, por el sync.
- **Detalle**: bajo demanda, cada vez que se abre con Internet. 1.351 detalles serían 1.351 peticiones, y PokeAPI permite 100 por hora.
- **Favoritos**: al marcar uno con Internet se descarga su detalle, para tenerlo sin conexión.
- **Imágenes**: cuando aparecen en pantalla (ADR-002).

**Sin bloqueos**: la app abre al instante con lo que haya. Las peticiones y el sync corren en segundo plano, y lo pesado corre en otros isolates (§10).

**Datos del usuario**: favoritos, preferencias, partidas y logros viven solo en Drift; el sync nunca los toca (OF-21).

---

## 8. Uso de GraphQL y estrategia de paginación

API: `https://graphql.pokeapi.co/v1beta2`.

**Consultas** (`pokemon_queries.dart`)
- Un **fragmento** `PokemonFields` con los campos de un Pokémon (número, nombre oficial, estadísticas, imágenes, tipos, habilidades y nombres de forma), compartido por el catálogo, la lista y el detalle.
- Los nombres traducibles se piden con la variable `$languages = ["es", "en"]` y `where: {language: {name: {_in: $languages}}}`.
- **Detalle en una sola petición**: variedades de la especie, grupos huevo, descripciones de habilidades, cadena de evolución, efectividad de tipos (solo contra los tipos del Pokémon), juegos y movimientos.
- **Movimientos sin repetir datos**: Eevee tiene 957 filas. Se piden en tres partes: filas solo con ids, cada movimiento una vez y cada grupo de juegos una vez (`distinct_on`).
- La lista filtra y ordena en el servidor (`$where`, `$orderBy`) con la misma búsqueda, filtros y orden que la base local.

**Paginación con `limit` y `offset`**
- **Lista con Internet**: páginas de **50** formas normales; la siguiente se pide al acercarse al final (scroll infinito). El `id` siempre desempata el orden, así las páginas no repiten ni saltan Pokémon.
- **Sync del catálogo**: páginas de **200** de todas las formas, ordenadas por `id`; termina cuando llega una página con menos de 200.
- Se usa `offset` porque PokeAPI (Hasura) no ofrece cursores.

**Cliente**
- `FetchPolicy.noCache`: siempre pregunta a la API; la única persistencia es Drift.
- Timeouts propios: **30 s** por petición y **5 s** para comprobar la conexión (RNF-RES-01).
- El JSON de la respuesta se convierte en otro isolate (`httpResponseDecoder` + `Isolate.run`).

---

## 9. Estrategia de sincronización

**Cuándo se sincroniza el catálogo (PS-04, OF-20)**

| Evento | Qué hace |
|---|---|
| Al abrir la app | Sync completo del catálogo |
| Al recuperar la conexión | Sync completo |
| Cada 10 minutos, mientras está en línea y en pantalla | Sync completo |
| Al deslizar hacia abajo en la lista | Recarga la lista desde la API y lanza el sync |
| Al abrir un detalle con Internet | Se descarga y sobrescribe el detalle de esa forma |

![Sincronización del catálogo](docs/diagramas/04-sincronizacion.png)

**Motor** (`PokemonCatalogSync`)
1. Lee `SyncMetadata` para saber en qué offset iba (0 si la última terminó bien).
2. Por cada página: anota «en curso» y el offset, pide 200 a la API, la guarda en **una transacción** y avanza.
3. Al terminar anota «éxito», la hora y offset 0. Si falla, anota «error» y deja el offset para continuar desde ahí.

**Garantías**
- **Sin duplicados (PS-05, PS-06)**: claves estables de PokeAPI (`id`) y *upsert* (`insertOnConflictUpdate`). Las relaciones de cada forma (tipos, habilidades, nombres de forma, movimientos, juegos) se reemplazan completas.
- **Sin datos a medias (RNF-RES-04)**: cada página y cada detalle se guardan en una transacción.
- **Reanudable (PS-07)**: el offset se guarda después de cada página.
- **Nunca dos a la vez (RNF-RES-03)**: el motor no empieza si ya hay uno en curso; dos widgets que piden el mismo detalle comparten la petición (`FutureProvider.family`).
- **Reintentos con backoff (RNF-RES-02)**: hasta 3 reintentos esperando 2, 4 y 8 s. Sin Internet no se reintenta: se espera a que vuelva la conexión.

**Restauración de datos alterados (OF-19, PS-12)**
Cada sync descarga el catálogo completo y lo escribe encima, y cada apertura del detalle con Internet sobrescribe ese detalle. Un dato alterado en la base vuelve al valor de PokeAPI en la siguiente comprobación (al abrir, al reconectar, cada 10 minutos o al abrir el detalle). Descargar y sobrescribir es a la vez detectar y restaurar; siempre gana PokeAPI. Las tablas del usuario no se tocan.

---

## 10. Persistencia local

SQLite con Drift, archivo `pokedex_database`, claves foráneas activadas (`PRAGMA foreign_keys = ON`).

**Modelo (PS-01)**: especies y formas separadas (una especie tiene varias formas; tipos, habilidades y movimientos son de cada forma). Los textos que dependen del idioma van en tablas de nombres con una fila por idioma.

![Modelo de datos local](docs/diagramas/02-modelo-datos.png)

| Grupo | Tablas |
|---|---|
| Catálogo | `PokemonSpecies`, `Pokemons`, `PokemonFormNames`, `Types`, `TypeNames`, `PokemonTypes`, `Abilities`, `AbilityNames`, `PokemonAbilities` |
| Detalle | `Evolutions`, `ItemNames`, `EggGroups`, `EggGroupNames`, `SpeciesEggGroups`, `VersionGroups`, `VersionGroupNames`, `Moves`, `MoveNames`, `PokemonMoves`, `PokemonGames`, `GameNames`, `TypeEfficacies` |
| Usuario | `Favorites`, `AppSettings`, `TriviaResults`, `TriviaAnswers`, `Achievements` |
| Sincronización | `SyncMetadata` (estado, última vez exitosa y offset por recurso; el detalle usa `pokemon_detail:<id>`) |

**Índices (RNF-REN-02)**

| Índice | Para qué |
|---|---|
| `idx_species_display_name` | Búsqueda por nombre |
| `idx_species_generation` | Filtro por generación |
| `idx_pokemon_types_type` | Filtro por tipo |
| `idx_pokemon_base_stat_total` | Orden por total |
| `PokemonSpecies.nationalDexNumber` (único) | Orden por número y búsqueda por número |
| `idx_pokemon_species` | Formas de una especie (selector de formas) |
| `idx_species_evolution_chain`, `idx_evolutions_from` | Cadena de evolución sin Internet |
| `idx_pokemon_moves_version` | Movimientos de una forma por juego |
| `idx_trivia_results_score` | Ranking de la trivia |
| `idx_trivia_answers_result` | Respuestas de una partida |

**Imágenes (PS-08)**: en Drift solo se guarda la URL. Cada imagen se guarda en una caché propia (**1.500 imágenes, 365 días**) y se decodifica al tamaño en que se ve (`memCacheWidth`, RNF-REN-04). Sin la imagen se muestra un ícono de respaldo.

**Rendimiento (RNF-REN-01, 03)**: listas con `ListView.builder`; el JSON se decodifica en otro isolate y Drift escribe en el isolate de `drift_flutter`.

---

## 11. Gestión de conectividad

| Estado | Símbolo | Significado |
|---|---|---|
| En línea | ● verde | Hay red y PokeAPI responde |
| Sin conexión | ○ gris | No se pudo llegar al servidor |
| Sin servicio | ▲ naranja | Hay red, pero PokeAPI no responde bien |
| Sincronizando | ↻ azul | Se está descargando el catálogo (tiene prioridad visual) |
| Verificando | ○ gris | La app acaba de abrir y aún no sabe el estado |

- **Estado real (IND-02)**: no basta con el Wi-Fi. Se envía a PokeAPI una consulta mínima (1 Pokémon, 5 s). Si responde, *En línea*; si el servidor responde con error, *Sin servicio*; si no se llega, *Sin conexión*; si se agota el tiempo, se desempata con `connectivity_plus`.
- **Cuándo se comprueba**: al abrir, al cambiar la red (esperando 1,5 s para que se estabilice), cada 30 s mientras no esté en línea, al tocar el indicador y cuando una petición falla.
- **Origen y vigencia (IND-04)**: al tocar el indicador se abre un panel con el estado, si los datos vienen de PokeAPI o de la base, y la hora.
- **Accesibilidad (IND-05)**: ícono y texto, no solo color, y una etiqueta `Semantics` con el estado, el origen y la hora completos.

![Estados de conectividad](docs/diagramas/05-estados-conexion.png)

**Simular que la API no responde (PA-08)**, solo en modo debug:
1. Mantener presionado el indicador → «Simulación activada: PokeAPI no responde».
2. Las consultas van a `https://graphql.pokeapi.co/simulacion-api-caida` (el mismo servidor, que responde 404 con HTML). El indicador muestra *Sin servicio* y los datos salen de la base.
3. Deslizar hacia abajo en la lista: la consola muestra los reintentos del sync con backoff (2, 4 y 8 s).
4. Mantener presionado otra vez para desactivarla; el indicador vuelve a *En línea* y la app sincroniza sola.

---

## 12. Funcionalidades adicionales implementadas

**Trivia (reglas documentadas, RF-TRV-02, 04 y 05)** — todas en `lib/features/trivia/domain/usecases/trivia_rules.dart`

| Regla | Valor |
|---|---|
| Preguntas por partida | 10, con 4 opciones |
| Tiempo por pregunta | 15 s (al agotarse cuenta como fallo) |
| Puntos | Acierto: 100 + 10 por cada segundo restante. Fallo: 0. Máximo 2.500 |
| Umbral sin Internet | Al menos 10 Pokémon con la imagen guardada (la silueta la necesita); si no, se explica cuántos hay |
| Ranking | Las 10 mejores partidas |

| Logro | Se desbloquea al… |
|---|---|
| Primera partida | Terminar una partida |
| Buen ojo | Acertar 7 o más en una partida |
| Maestro Pokémon | Acertar las 10 |
| Rayo | Conseguir 2.000 puntos o más |
| Constante | Jugar 5 partidas |

**Idiomas**: la trivia está en español e inglés (`lib/l10n`). El ícono de idioma de la trivia cambia también el idioma de los datos de PokeAPI en toda la app (tipos, habilidades, movimientos, grupos huevo, juegos), porque se guardan los dos idiomas.

**Otras**
- Pokémon Card compartible como imagen (`RepaintBoundary` → PNG → `share_plus`), también sin Internet.
- Tarjetas y barras con el color del tipo principal.
- Selector de formas con la forma anterior visible mientras carga la nueva.
- Medición del tiempo de guardado de favoritos en consola (RF-FAV-04, menos de 150 ms).

**Accesibilidad (RNF-ACC)**: etiquetas `Semantics` y *tooltips*, contraste mínimo 4.5:1 en textos secundarios, zonas táctiles de 48 dp, estados con ícono y texto además de color, y anchos que crecen con la letra del sistema (200 %).

---

## 13. Limitaciones conocidas

- **Límite de PokeAPI (100 peticiones por hora)**: el sync completo son 7 peticiones; sumado a la lista y los detalles con Internet, un uso muy intenso puede recibir el error 429 por un rato. La app sigue con los datos guardados y lo indica.
- **Idioma**: solo la trivia está traducida; el resto de los textos propios de la app está en español. Algunas formas (Gigamax) no tienen nombre en español en PokeAPI y se muestran en inglés.
- **Wi-Fi sin salida a Internet** (portal cautivo): se muestra *Sin servicio* en vez de *Sin conexión*.
- **Detalles nunca abiertos**: sin Internet muestran lo del catálogo y un aviso de que falta descargar el detalle.
- **Imágenes nunca vistas**: sin Internet se muestra un ícono de respaldo.
- **Sin migraciones**: un cambio de esquema exige reinstalar (la app no está publicada).

---

## Capturas

En [docs/capturas](docs/capturas): lista, detalle, favoritos, trivia y el indicador en sus cuatro estados (en línea, sin conexión, sin servicio y sincronizando).

---

## Decisiones de arquitectura (ADR)

- [ADR-001 — Drift como persistencia local](docs/adr/001-drift-persistencia-local.md)
- [ADR-002 — Imágenes guardadas bajo demanda](docs/adr/002-imagenes-cache-bajo-demanda.md)
- [ADR-003 — Fuente de los datos según la conexión](docs/adr/003-fuente-segun-conexion.md)

---

## Uso de inteligencia artificial

Durante el desarrollo se usó **Claude** (Anthropic) como asistente para explicar conceptos, proponer diseños y código, y revisar el proyecto. Todo el código fue revisado, probado y entendido por el autor, que es responsable de él.
