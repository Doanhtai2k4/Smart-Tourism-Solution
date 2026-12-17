// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_chat_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(aiChatRepository)
final aiChatRepositoryProvider = AiChatRepositoryProvider._();

final class AiChatRepositoryProvider
    extends
        $FunctionalProvider<
          AiChatRepository,
          AiChatRepository,
          AiChatRepository
        >
    with $Provider<AiChatRepository> {
  AiChatRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'aiChatRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$aiChatRepositoryHash();

  @$internal
  @override
  $ProviderElement<AiChatRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AiChatRepository create(Ref ref) {
    return aiChatRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AiChatRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AiChatRepository>(value),
    );
  }
}

String _$aiChatRepositoryHash() => r'8e22e79c22dd353b2bf86ff840a2cad9dabf22f9';

@ProviderFor(aiChatMessages)
final aiChatMessagesProvider = AiChatMessagesFamily._();

final class AiChatMessagesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AiChatMessage>>,
          List<AiChatMessage>,
          Stream<List<AiChatMessage>>
        >
    with
        $FutureModifier<List<AiChatMessage>>,
        $StreamProvider<List<AiChatMessage>> {
  AiChatMessagesProvider._({
    required AiChatMessagesFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: null,
         name: r'aiChatMessagesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$aiChatMessagesHash();

  @override
  String toString() {
    return r'aiChatMessagesProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<AiChatMessage>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<AiChatMessage>> create(Ref ref) {
    final argument = this.argument as (String, String);
    return aiChatMessages(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is AiChatMessagesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$aiChatMessagesHash() => r'c5b18497cd3137b61fb196fd94271743e8b73af8';

final class AiChatMessagesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<AiChatMessage>>,
          (String, String)
        > {
  AiChatMessagesFamily._()
    : super(
        retry: null,
        name: r'aiChatMessagesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AiChatMessagesProvider call(String userId, String tripId) =>
      AiChatMessagesProvider._(argument: (userId, tripId), from: this);

  @override
  String toString() => r'aiChatMessagesProvider';
}
