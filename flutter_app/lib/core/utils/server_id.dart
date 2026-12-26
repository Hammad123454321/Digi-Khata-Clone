/// Whether [id] is a server id (a MongoDB ObjectId) rather than the UUID a
/// record gets while it exists only on this device.
bool isServerId(String id) => RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(id);
