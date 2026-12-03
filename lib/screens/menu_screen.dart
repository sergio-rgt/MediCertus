import 'package:flutter/material.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import 'pacientes_screen.dart';
import 'usuarios_screen.dart';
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

  // Widget para crear cada una de las tarjetas
  Widget _crearModulo(
    BuildContext context, {
    required String titulo,
    required String descripcion,
    required IconData icono,
    required Color colorTema,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorTema.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icono, color: colorTema, size: 30),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        descripcion,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios, color: Colors.grey.shade400, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rol = int.tryParse(usuario.rol);
    
    // Lógica de permisos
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
      
      // 1. APP BAR LIMPIO (Solo título y botón de salir)
      appBar: AppBar(
        title: const Text('MediCertus'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () => _cerrarSesion(context),
          ),
        ],
      ),

      // 2. CUERPO CON LAS TARJETAS UNA DEBAJO DE OTRA
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Saludo al usuario
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: const Color(0xFF1565C0).withOpacity(0.1),
                    child: const Icon(Icons.person, size: 35, color: Color(0xFF1565C0)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bienvenido, ${usuario.nombre}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2C3E50),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Usuario: ${usuario.coduser}  |  $nombreRol',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),

              const Text(
                'MENÚ PRINCIPAL',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),

              // 3. LAS TARJETAS (Filtradas por rol)
              if (puedeUsuarios)
                _crearModulo(
                  context,
                  titulo: 'Usuarios',
                  descripcion: 'Administración de usuarios y accesos',
                  icono: Icons.admin_panel_settings_rounded,
                  colorTema: Colors.deepPurple,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const UsuariosScreen())),
                ),

              if (puedePacientes)
                _crearModulo(
                  context,
                  titulo: 'Pacientes',
                  descripcion: 'Registro y consulta de pacientes',
                  icono: Icons.people_alt_rounded,
                  colorTema: Colors.blue,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => PacientesScreen(usuario: usuario))),
                ),

              if (puedeServicios)
                _crearModulo(
                  context,
                  titulo: 'Servicios',
                  descripcion: 'Atenciones médicas y triaje',
                  icono: Icons.medical_services_rounded,
                  colorTema: Colors.teal,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ServiciosScreen())),
                ),
                
              // Mensaje si el rol no tiene módulos
              if (!puedeUsuarios && !puedePacientes && !puedeServicios)
                const Text('No hay módulos autorizados para este rol.'),
            ],
          ),
        ),
      ),
    );
  }
}