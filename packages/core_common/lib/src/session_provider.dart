import 'package:core_common/core_common.dart';

abstract interface class SessionProvider {
  Future<UserSession?> current();
}

class TokenSessionProvider implements SessionProvider {
  const TokenSessionProvider({required this._tokenStore});

  final TokenStore _tokenStore;

  @override
  Future<UserSession?> current() async {
    final tokens = await _tokenStore.read();
    return tokens == null
        ? null
        : JwtDecoder.sessionFromToken(tokens.accessToken);
  }
}
