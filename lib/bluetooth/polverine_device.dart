class PolverineDeviceModel {
  String? id;
  String myName = '';

  String get name => myName.isNotEmpty ? myName : id ?? 'POLVERINE';

  @override
  String toString() => 'id: $id, myName: $myName';

  void resetDevice() {
    id = null;
    myName = '';
  }
}
