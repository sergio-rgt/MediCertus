import 'package:flutter/material.dart';
import '../models/usuario.dart';
import '../services/usuario_service.dart';

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  final UsuarioService _service = UsuarioService();
  late Future<List<Usuario>> _usuariosFuture;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
  }

  void _cargarUsuarios() {
    _usuariosFuture = _service.obtenerUsuarios();
  }

  Future<void> _actualizar() async {
    setState(() { _cargarUsuarios(); });
    try { await _usuariosFuture; } catch (_) {}
  }

  String _nombreRol(String rol) {
    switch (rol) {
      case '1': return 'Administrador';
      case '2': return 'Operador';
      case '3': return 'Médico';
      default: return 'Desconocido';
    }
  }

  // --- FORMULARIO DE CREACIÓN ---
     void _mostrarFormularioUsuario({Usuario? usuarioEditar}) {
    final formKey = GlobalKey<FormState>();
    final coduserController = TextEditingController(text: usuarioEditar?.coduser ?? '');
    final passController = TextEditingController();
    final nombreController = TextEditingController(text: usuarioEditar?.nombre ?? '');
    
    // Validación del rol (por si viene nulo o desconocido)
    String rolSeleccionado = usuarioEditar?.rol ?? '1';
    if (!['1', '2', '3'].contains(rolSeleccionado)) {
      rolSeleccionado = '1'; 
    }

    // NUEVO: Variable para el estado (1 = Activo, 0 = Inactivo)
    int estadoSeleccionado = usuarioEditar?.flgactivo ?? 1;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(usuarioEditar == null ? 'Nuevo Usuario' : 'Editar Usuario'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nombreController,
                    decoration: const InputDecoration(labelText: 'Nombre Completo'),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  TextFormField(
                    controller: coduserController,
                    decoration: const InputDecoration(labelText: 'Usuario (coduser)'),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  // Solo pedimos contraseña si es un usuario NUEVO
                  if (usuarioEditar == null)
                    TextFormField(
                      controller: passController,
                      decoration: const InputDecoration(labelText: 'Contraseña'),
                      obscureText: true,
                      validator: (v) => v!.length < 4 ? 'Mínimo 4 caracteres' : null,
                    ),
                  const SizedBox(height: 16),
                  
                  // Dropdown de Rol
                  DropdownButtonFormField<String>(
                    value: rolSeleccionado,
                    decoration: const InputDecoration(labelText: 'Rol'),
                    items: const [
                      DropdownMenuItem(value: '1', child: Text('Administrador')),
                      DropdownMenuItem(value: '2', child: Text('Operador')),
                      DropdownMenuItem(value: '3', child: Text('Médico')),
                    ],
                    onChanged: (val) => rolSeleccionado = val!,
                  ),
                  
                  const SizedBox(height: 16),

                  // NUEVO: Dropdown de Estado
                  DropdownButtonFormField<int>(
                    value: estadoSeleccionado,
                    decoration: const InputDecoration(labelText: 'Estado'),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('Activo')),
                      DropdownMenuItem(value: 0, child: Text('Inactivo')),
                    ],
                    onChanged: (val) => estadoSeleccionado = val!,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
                    final data = {
                      'coduser': coduserController.text.trim(),
                      'nombre': nombreController.text.trim(),
                      'flgactivo': estadoSeleccionado, // <-- AQUÍ ENVIAMOS EL ESTADO SELECCIONADO
                      'rol': int.parse(rolSeleccionado),
                    };
                    
                    // Si es nuevo, agregamos la contraseña
                    if (usuarioEditar == null) {
                      data['password'] = passController.text;
                    }

                    await _service.guardarUsuario(data, id: usuarioEditar?.iduser);
                    
                    if (context.mounted) Navigator.pop(context);
                    _actualizar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(usuarioEditar == null ? 'Usuario creado' : 'Usuario actualizado'))
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                }
              },
              child: Text(usuarioEditar == null ? 'Guardar' : 'Actualizar'),
            ),
          ],
        );
      },
    );
  }
    Future<void> _eliminarUsuario(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar usuario?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _service.eliminarUsuario(id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Usuario eliminado')));
          _actualizar();
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      appBar: AppBar(
        title: const Text('Gestión de Usuarios'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _actualizar),
        ],
      ),
      body: Column(
        children: [
          // BUSCADOR
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, usuario o rol...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              onChanged: (val) => setState(() => _busqueda = val.toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Usuario>>(
              future: _usuariosFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));

                var usuarios = snapshot.data ?? [];
                // FILTRADO DE BÚSQUEDA
                if (_busqueda.isNotEmpty) {
                  usuarios = usuarios.where((u) {
                    final rolTxt = _nombreRol(u.rol).toLowerCase();
                    return u.nombre.toLowerCase().contains(_busqueda) || 
                           u.coduser.toLowerCase().contains(_busqueda) ||
                           rolTxt.contains(_busqueda);
                  }).toList();
                }

                if (usuarios.isEmpty) return const Center(child: Text('No se encontraron usuarios'));

                return RefreshIndicator(
                  onRefresh: _actualizar,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 90),
                    itemCount: usuarios.length,
                    itemBuilder: (context, index) {
                      final u = usuarios[index];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: CircleAvatar(
                            backgroundColor: u.flgactivo == 1 ? Colors.blue.shade100 : Colors.grey.shade300,
                            child: Icon(Icons.person, color: u.flgactivo == 1 ? Colors.blue : Colors.grey),
                          ),
                          title: Text(u.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Usuario: ${u.coduser}\nRol: ${_nombreRol(u.rol)}'),
                                                  trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              u.flgactivo == 1 ? 'Activo' : 'Inactivo',
                              style: TextStyle(
                                color: u.flgactivo == 1 ? Colors.green : Colors.red, 
                                fontWeight: FontWeight.bold
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.orange),
                              onPressed: () => _mostrarFormularioUsuario(usuarioEditar: u),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _eliminarUsuario(u.iduser),
                            ),
                          ],
                        ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
        floatingActionButton: FloatingActionButton(
        onPressed: () => _mostrarFormularioUsuario(), // <-- Llamada para nuevo
        child: const Icon(Icons.add),
      ),
    );
  }
}