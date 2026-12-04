/// Los campos de un Pokémon que piden el catálogo, la lista y el detalle.
/// Se escriben una sola vez y cada consulta los incluye con `...PokemonFields`.
/// Los nombres vienen en los idiomas de la variable `$languages`.
const pokemonFieldsFragment = r'''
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
}
''';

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

const fetchPokemonDetailQuery =
    r'''
query FetchPokemonDetail($id: Int!, $languages: [String!]!) {
  pokemon(where: {id: {_eq: $id}}) {
    ...PokemonFields
    pokemonspecy {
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
  }
}
''' +
        pokemonFieldsFragment;