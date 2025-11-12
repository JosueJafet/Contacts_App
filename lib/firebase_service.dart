import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService { // Renombrado de FirestoneService a FirestoreService
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collectionName = 'contacts'; // Nueva colección: 'contacts'

  // 1. Crear contacto (con nombre, teléfono, email, y favorito por defecto)
  Future<void> addContact(
    String name,
    String phone,
    String email,
  ) async {
    await _db.collection(_collectionName).add({
      'name': name,
      'phone': phone,
      'email': email,
      'favorite': false, // Nuevo campo: por defecto 'false'
      'createdAt': FieldValue.serverTimestamp(), // usa la hora del servidor
    });
  }

  // 2. Leer contactos ordenados por fecha de creación (en tiempo real)
  Stream<QuerySnapshot> getContactsStream() {
    return _db
        .collection(_collectionName)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // 3. Actualizar contacto (nombre, teléfono, email y favorito)
  Future<void> updateContact(
    String id,
    String name,
    String phone,
    String email,
    bool favorite,
  ) async {
    await _db.collection(_collectionName).doc(id).update({
      'name': name,
      'phone': phone,
      'email': email,
      'favorite': favorite, // Actualiza el estado de favorito
    });
  }
  
  // Nuevo método: Solo para alternar el estado de favorito (Toggle)
  Future<void> toggleFavorite(String id, bool currentValue) async {
    await _db.collection(_collectionName).doc(id).update({
      'favorite': !currentValue, // Invierte el valor
    });
  }

  // 4. Eliminar contacto
  Future<void> deleteContact(String id) async {
    await _db.collection(_collectionName).doc(id).delete();
  }
}