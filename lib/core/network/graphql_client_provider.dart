import 'dart:convert';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart';

import 'api_outage_simulation.dart';

const pokeApiUrl = 'https://graphql.pokeapi.co/v1beta2';

final graphQLClientProvider = Provider<GraphQLClient>((ref) {
  return GraphQLClient(
    // Cada consulta revisa el interruptor: si la simulación está activa,
    // va a la dirección que falla; si no, a PokeAPI.
    link: Link.split(
      (_) => ref.read(apiOutageSimulationProvider),
      HttpLink(simulatedOutageUrl),
      HttpLink(
        pokeApiUrl,
        // El texto JSON de la respuesta se convierte en mapa en otro isolate,
        // no en el que dibuja la pantalla (RNF-REN-03): una página del
        // catálogo son 200 Pokémon y el detalle de Eevee trae 957
        // movimientos. Solo se pasan los bytes; Isolate.run devuelve el mapa
        // sin copiarlo.
        httpResponseDecoder: (response) {
          final bytes = response.bodyBytes;
          return Isolate.run(
            () => jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>?,
          );
        },
      ),
    ),
    cache: GraphQLCache(),
    queryRequestTimeout: null,
    defaultPolicies: DefaultPolicies(
      query: Policies(fetch: FetchPolicy.noCache),
    ),
  );
});
