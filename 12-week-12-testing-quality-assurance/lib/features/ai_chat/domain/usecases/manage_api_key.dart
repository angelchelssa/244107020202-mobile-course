import '../repositories/ai_chat_repository.dart';

class ManageApiKey {
  const ManageApiKey(this._repository);

  final AiChatRepository _repository;

  Future<String?> getApiKey() => _repository.getApiKey();

  Future<void> saveApiKey(String apiKey) => _repository.saveApiKey(apiKey);

  Future<void> removeApiKey() => _repository.removeApiKey();
}

