import 'dart:isolate';

class IsolatePool {
  final int size;
  final List<SendPort> workers = [];
  int index = 0;

  IsolatePool(this.size);

  Future<void> init(void Function(SendPort) workerFunction) async {
    for (int i = 0; i < size; i++) {
      final receivePort = ReceivePort();
      await Isolate.spawn(workerFunction, receivePort.sendPort);
      final sendPort = await receivePort.first as SendPort;
      workers.add(sendPort);
    }
  }

  Future<T> run<T>(dynamic data) async {
    final sendPort = workers[index];
    index = (index + 1) % workers.length;
    final response = ReceivePort();
    sendPort.send([data, response.sendPort]);
    return await response.first as T;
  }
}
