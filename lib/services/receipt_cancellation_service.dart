class ReceiptCancellationService {
  const ReceiptCancellationService();

  String buildContent({
    required String originalContent,
    required String folio,
    required String reason,
    required String actor,
    required DateTime cancelledAt,
    required Iterable<String> assetOwnerSnapshots,
  }) {
    final cleanReason = reason.trim();
    final cleanActor = actor.trim();
    if (cleanReason.isEmpty) {
      throw ArgumentError.value(reason, 'reason', 'El motivo es obligatorio.');
    }
    if (cleanActor.isEmpty) {
      throw ArgumentError.value(actor, 'actor', 'El actor es obligatorio.');
    }
    return [
      originalContent.trim(),
      '[ANULACION]',
      'Estatus de resguardo: Cancelado',
      'Folio anulado: ${folio.trim()}',
      'Motivo de anulacion: $cleanReason',
      'Actor de anulacion: $cleanActor',
      'Fecha/hora de anulacion: ${cancelledAt.toUtc().toIso8601String()}',
      'Asignaciones: NO MODIFICADAS automaticamente',
      ...assetOwnerSnapshots.map((value) => 'Propietario al anular: $value'),
    ].where((line) => line.isNotEmpty).join('\n');
  }
}
