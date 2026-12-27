class UserHolder {
  UserHolder({this.current});
  final String? Function()? current;
  String? _uid;

  String? get uid => current == null ? _uid : current!();

  void setUid(String? uid) {
    _uid = uid;
  }
}
