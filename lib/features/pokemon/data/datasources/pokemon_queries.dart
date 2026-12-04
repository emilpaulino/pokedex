/// Los nombres de una forma en los idiomas de la variable `$languages`.
/// Se leen de su `pokemon_form` principal (`is_default`); las demás son
/// cosméticas (Unown, Vivillon). La forma normal de cada especie no trae
/// nombres.
const pokemonFormNamesFragment = r'''
fragment PokemonFormNames on pokemon {
  pokemonforms(where: {is_default: {_eq: true}}) {
    pokemonformnames(where: {language: {name: {_in: $languages}}}) {
      name
      language {
        name
      }
    }
  }
}
''';

/// Los campos de un Pokémon que piden el catálogo, la lista y el detalle.
/// Se escriben una sola vez y cada consulta los incluye con `...PokemonFields`.
/// Los nombres vienen en los idiomas de la variable `$languages`.
const pokemonFieldsFragment =
    r'''
fragment PokemonFields on pokemon {
  id
  name
  is_default
  height
  weight
  pokemonspecy {
    id
    name
    generation_id
    pokemonspeciesnames(where: {language: {name: {_eq: "en"}}}) {
      name
    }
  }
  pokemonstats {
    base_stat
    stat {
      name
    }
  }
  pokemonsprites {
    artwork: sprites(path: "other.official-artwork.front_default")
    shiny: sprites(path: "other.official-artwork.front_shiny")
    sprite: sprites(path: "front_default")
  }
  pokemontypes(order_by: {slot: asc}) {
    slot
    type {
      id
      name
      typenames(where: {language: {name: {_in: $languages}}}) {
        name
        language {
          name
        }
      }
    }
  }
  pokemonabilities {
    is_hidden
    ability {
      id
      name
      abilitynames(where: {language: {name: {_in: $languages}}}) {
        name
        language {
          name
        }
      }
    }
  }
  ...PokemonFormNames
}
''' +
    pokemonFormNamesFragment;

const fetchPokemonPageQuery =
    r'''
query FetchPokemonPage($limit: Int!, $offset: Int!, $languages: [String!]!) {
  pokemon(limit: $limit, offset: $offset, order_by: {id: asc}) {
    ...PokemonFields
  }
}
''' +
    pokemonFieldsFragment;

const fetchPokemonListQuery =
    r'''
query FetchPokemonList(
  $limit: Int!
  $offset: Int!
  $where: pokemon_bool_exp!
  $orderBy: [pokemon_order_by!]!
  $languages: [String!]!
) {
  pokemon(limit: $limit, offset: $offset, where: $where, order_by: $orderBy) {
    ...PokemonFields
  }
}
''' +
    pokemonFieldsFragment;

/// El detalle: los campos comunes, las variedades de la especie (selector de
/// formas), los egg groups, la descripción de cada habilidad, la cadena de
/// evolución, la efectividad de cada tipo atacante contra sus tipos y los
/// juegos en que aparece, y los movimientos.
///
/// Los movimientos se piden en tres partes para no repetir datos: Eevee tiene
/// 957 filas, y si cada fila trajera el movimiento y el juego completos la
/// respuesta sería varias veces más grande.
/// - moveRows: cada fila con solo ids, método y nivel;
/// - moveDetails: cada movimiento una sola vez (distinct_on), con su tipo y
///   sus nombres;
/// - moveVersionGroups: cada grupo de juegos una sola vez, con su orden y los
///   nombres de sus versiones.
const fetchPokemonDetailQuery =
    r'''
query FetchPokemonDetail($id: Int!, $languages: [String!]!) {
  pokemon(where: {id: {_eq: $id}}) {
    ...PokemonFields
    pokemonspecy {
      evolution_chain_id
      pokemons(order_by: [{is_default: desc}, {id: asc}]) {
        id
        name
        is_default
        ...PokemonFormNames
      }
      pokemonegggroups {
        egggroup {
          id
          name
          egggroupnames(where: {language: {name: {_in: $languages}}}) {
            name
            language {
              name
            }
          }
        }
      }
      evolutionchain {
        pokemonspecies(order_by: {order: asc}) {
          id
          name
          generation_id
          evolves_from_species_id
          pokemonspeciesnames(where: {language: {name: {_eq: "en"}}}) {
            name
          }
          pokemonevolutions(where: {is_default: {_eq: true}}) {
            min_level
            min_happiness
            time_of_day
            evolutiontrigger {
              name
            }
            item {
              name
              itemnames(where: {language: {name: {_in: $languages}}}) {
                name
                language {
                  name
                }
              }
            }
          }
        }
      }
    }
    pokemonabilities {
      ability {
        id
        abilityflavortexts(
          where: {language: {name: {_in: $languages}}}
          order_by: {version_group_id: desc}
        ) {
          flavor_text
          language {
            name
          }
        }
      }
    }
    typeEfficacies: pokemontypes {
      type {
        id
        TypeefficaciesByTargetTypeId {
          damage_factor
          type {
            id
            name
            typenames(where: {language: {name: {_in: $languages}}}) {
              name
              language {
                name
              }
            }
          }
        }
      }
    }
    pokemongameindices {
      version {
        id
        name
        versionnames(where: {language: {name: {_in: $languages}}}) {
          name
          language {
            name
          }
        }
      }
    }
    moveRows: pokemonmoves(
      where: {movelearnmethod: {name: {_in: ["level-up", "machine", "tutor", "egg"]}}}
    ) {
      level
      move_id
      version_group_id
      movelearnmethod {
        name
      }
    }
    moveDetails: pokemonmoves(
      where: {movelearnmethod: {name: {_in: ["level-up", "machine", "tutor", "egg"]}}}
      distinct_on: move_id
      order_by: {move_id: asc}
    ) {
      move {
        id
        name
        type {
          id
          name
          typenames(where: {language: {name: {_in: $languages}}}) {
            name
            language {
              name
            }
          }
        }
        movenames(where: {language: {name: {_in: $languages}}}) {
          name
          language {
            name
          }
        }
      }
    }
    moveVersionGroups: pokemonmoves(
      where: {movelearnmethod: {name: {_in: ["level-up", "machine", "tutor", "egg"]}}}
      distinct_on: version_group_id
      order_by: {version_group_id: asc}
    ) {
      versiongroup {
        id
        name
        order
        versions(order_by: {id: asc}) {
          versionnames(where: {language: {name: {_in: $languages}}}) {
            name
            language {
              name
            }
          }
        }
      }
    }
  }
}
''' +
    pokemonFieldsFragment;
