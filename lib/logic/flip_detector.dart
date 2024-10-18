import 'dart:async';

enum FlipState { faceUp, faceDown }

const faceDownZ = -8.0;
const faceUpZ = -6.0;
const faceDownHold = Duration(milliseconds: 1500);
const faceUpHold = Duration(milliseconds: 500);

Stream<FlipState> detectFlips(Stream<double> z) {
  late final StreamController<FlipState> controller;
  StreamSubscription<double>? sub;
  Timer? pending;
  var state = FlipState.faceUp;

  void onZ(double value) {
    final flipping = state == FlipState.faceUp
        ? value < faceDownZ
        : value > faceUpZ;
    if (!flipping) {
      pending?.cancel();
      pending = null;
      return;
    }
    pending ??= Timer(
      state == FlipState.faceUp ? faceDownHold : faceUpHold,
      () {
        pending = null;
        state = state == FlipState.faceUp
            ? FlipState.faceDown
            : FlipState.faceUp;
        controller.add(state);
      },
    );
  }

  controller = StreamController<FlipState>(
    onListen: () => sub = z.listen(onZ, onError: controller.addError),
    onCancel: () {
      pending?.cancel();
      return sub?.cancel();
    },
  );
  return controller.stream;
}
