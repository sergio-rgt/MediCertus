import 'package:flutter/material.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import 'pacientes_screen.dart';
import 'usuarios_screen.dart'; // <-- Asegúrate de tener estos imports
import 'servicios_screen.dart';

class MenuScreen extends StatelessWidget {
  final Usuario usuario;

  const MenuScreen({super.key, required this.usuario});

  Future<void> _cerrarSesion(BuildContext context) async {
    try {
      await AuthService().eliminarToken();
      if (!context.mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cerrar la sesión')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rol = int.tryParse(usuario.rol);
    
    // Permisos según el rol
    final puedeUsuarios = rol == 1;
    final puedePacientes = rol == 1 || rol == 2 || rol == 3;
    final puedeServicios = rol == 1 || rol == 3;

    final nombreRol = switch (rol) {
      1 => 'Administrador',
      2 => 'Operador',
      3 => 'Médico',
      _ => 'Sin rol',
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      
      // 1. EL APP BAR CON EL BOTÓN DE MENÚ
      appBar: AppBar(
        title: const Text('MediCertus'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        // El icono de hamburguesa se agrega automáticamente al definir un Drawer
      ),

      // 2. LA VENTANA LATERAL (DRAWER)
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Encabezado del menú lateral
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Color(0xFF1565C0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, size: 40, color: Color(0xFF1565C0)),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    usuario.nombre,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    nombreRol,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            
            // MÓDULOS EN EL MENÚ LATERAL
            if (puedeUsuarios)
              ListTile(
                leading: const Icon(Icons.admin_panel_settings, color: Colors.deepPurple),
                title: const Text('Usuarios'),
                onTap: () {
                  Navigator.pop(context); // Cierra el menú lateral
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const UsuariosScreen()));
                },
              ),

            if (puedePacientes)
              ListTile(
                leading: const Icon(Icons.people_alt, color: Colors.blue),
                title: const Text('Pacientes'),
                onTap: () {
                  Navigator.pop(context); // Cierra el menú lateral
                  Navigator.push(context, MaterialPageRoute(builder: (context) => PacientesScreen(usuario: usuario)));
                },
              ),

            if (puedeServicios)
              ListTile(
                leading: const Icon(Icons.medical_services, color: Colors.teal),
                title: const Text('Servicios'),
                onTap: () {
                  Navigator.pop(context); // Cierra el menú lateral
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const ServiciosScreen()));
                },
              ),

            const Divider(),

            // BOTÓN CERRAR SESIÓN
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Cerrar Sesión', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _cerrarSesion(context);
              },
            ),
          ],
        ),
      ),

      // 3. EL CUERPO PRINCIPAL (Limpio, sin las tarjetas)
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_hospital, size: 100, color: Colors.blue.shade200),
            const SizedBox(height: 20),
            const Text(
              'Bienvenido a MediCertus',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF2C3E50)),
            ),
            const SizedBox(height: 10),
            const Text(
              'Usa el menú de la izquierda para navegar',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}