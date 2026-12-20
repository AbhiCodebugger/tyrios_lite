import 'package:core_common/src/token_pair.dart';

abstract interface class TokenStore {
  Future<TokenPair?> read();
  Future<void> save(TokenPair tokens);
  Future<void> clear();
}
