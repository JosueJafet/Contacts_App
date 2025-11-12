// main.dart (Corregido)

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// Asegúrate de que estos archivos existen en tu proyecto
import 'firebase_config.dart'; 
import 'firebase_service.dart'; // El nombre del archivo debe ser 'firestore_service.dart'

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Asume que firebase_config.dart tiene la variable firebaseConfig
  await Firebase.initializeApp(options: firebaseConfig);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Contacts App',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueGrey,
      ),
      home: const ContactsPage(), 
    );
  }
}

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  
  final FirestoreService _service = FirestoreService();

  // Función para abrir el diálogo de AGREGAR contacto
  Future<void> _showAddContactDialog() async {
    // ⭐️ CORRECCIÓN: Usar Map<String, dynamic> para manejar tipos de valores mixtos si fuera necesario, 
    // aunque en este caso solo devuelve Strings, lo hacemos por consistencia.
    final result = await showDialog<Map<String, dynamic>>( 
      context: context,
      builder: (_) => const _ContactDialog(
        title: 'Agregar Contacto',
        initialName: '',
        initialPhone: '',
        initialEmail: '',
        isEditing: false,
      ),
    );

    if (result != null && (result['name'] as String).isNotEmpty) {
      await _service.addContact(
        result['name']! as String,
        result['phone']! as String,
        result['email']! as String,
      );
    }
  }

  // Función para abrir el diálogo de EDITAR contacto
  Future<void> _showEditContactDialog(
    String id,
    String oldName,
    String oldPhone,
    String oldEmail,
    bool oldFavorite,
  ) async {
    // ⭐️ CORRECCIÓN: Usar Map<String, dynamic> para manejar String (name, phone, email) y bool (favorite)
    final result = await showDialog<Map<String, dynamic>>( 
      context: context,
      builder: (_) => _ContactDialog(
        title: 'Editar Contacto',
        initialName: oldName,
        initialPhone: oldPhone,
        initialEmail: oldEmail,
        initialFavorite: oldFavorite,
        isEditing: true,
      ),
    );

    if (result != null && (result['name'] as String).isNotEmpty) {
      await _service.updateContact(
        id,
        result['name']! as String,
        result['phone']! as String,
        result['email']! as String,
        result['favorite']! as bool, // Aseguramos que 'favorite' sea un bool
      );
    }
  }

  // Función para eliminar
  Future<void> _deleteContact(String id) async {
    await _service.deleteContact(id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contactos Personales')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _service.getContactsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('¡Aún no hay contactos!'));
                }
                
                final contacts = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: contacts.length,
                  itemBuilder: (context, i) {
                    final doc = contacts[i];
                    final id = doc.id;
                    // Se usa el operador 'as String' o 'as bool' para asegurar el tipo
                    final name = doc['name'] as String? ?? 'Sin Nombre';
                    final phone = doc['phone'] as String? ?? 'Sin Teléfono';
                    final email = doc['email'] as String? ?? 'Sin Email';
                    final favorite = doc['favorite'] as bool? ?? false;

                    return ListTile(
                      leading: Icon(
                        favorite ? Icons.star : Icons.star_border,
                        color: favorite ? Colors.amber : Colors.grey,
                      ),
                      title: Text(name),
                      subtitle: Text(
                        favorite 
                            ? '¡Contacto Favorito! Toca para detalles.'
                            : 'Toca para ver detalles',
                      ),
                      
                      onTap: () => _showEditContactDialog(
                        id,
                        name,
                        phone,
                        email,
                        favorite,
                      ),
                      
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Botón para alternar favorito directamente
                          IconButton(
                            icon: Icon(
                              favorite ? Icons.favorite : Icons.favorite_border,
                              color: favorite ? Colors.red : Colors.grey,
                            ),
                            onPressed: () => _service.toggleFavorite(id, favorite),
                          ),
                          // Botón para eliminar
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => _deleteContact(id),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddContactDialog,
        tooltip: 'Agregar Contacto',
        child: const Icon(Icons.person_add),
      ),
    );
  }
}

// Widget de Diálogo reutilizable para Agregar y Editar
class _ContactDialog extends StatefulWidget {
  final String title;
  final String initialName;
  final String initialPhone;
  final String initialEmail;
  final bool? initialFavorite;
  final bool isEditing;

  const _ContactDialog({
    super.key,
    required this.title,
    required this.initialName,
    required this.initialPhone,
    required this.initialEmail,
    this.initialFavorite,
    required this.isEditing,
  });

  @override
  State<_ContactDialog> createState() => __ContactDialogState();
}

class __ContactDialogState extends State<_ContactDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late bool _favorite; // Estado local de favorito

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _phoneCtrl = TextEditingController(text: widget.initialPhone);
    _emailCtrl = TextEditingController(text: widget.initialEmail);
    // Inicializa el estado local de favorito
    _favorite = widget.initialFavorite ?? false; 
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            TextField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(labelText: 'Teléfono'),
              keyboardType: TextInputType.phone,
            ),
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Correo Electrónico'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 10),
            // CheckboxListTile para el campo 'favorite'
            if (widget.isEditing) // Solo si estamos editando
              CheckboxListTile(
                title: const Text('Marcar como Favorito'),
                value: _favorite,
                onChanged: (bool? newValue) {
                  setState(() {
                    _favorite = newValue ?? false;
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
              ),
            // Requisito funcional: mostrar detalles (Teléfono y Correo)
            // Se muestran en el diálogo de edición ya que es lo que se abre al hacer tap
            if (widget.isEditing) 
              Container(
                padding: const EdgeInsets.only(top: 16),
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Detalles Actuales:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('Teléfono: ${widget.initialPhone}'),
                    Text('Email: ${widget.initialEmail}'),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            // Devolver los datos del contacto
            Navigator.pop(context, {
              'name': _nameCtrl.text.trim(),
              'phone': _phoneCtrl.text.trim(),
              'email': _emailCtrl.text.trim(),
              'favorite': _favorite, // Devolvemos el estado de favorito (bool)
            });
          },
          child: Text(widget.isEditing ? 'Guardar Cambios' : 'Agregar'),
        ),
      ],
    );
  }
}
