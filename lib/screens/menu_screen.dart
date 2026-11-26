import 'package:flutter/material.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import 'pacientes_screen.dart';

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

  Widget _crearModulo(
    BuildContext context, {
    required String titulo,
    required String descripcion,
    required IconData icono,
    required Color colorTema,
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
          onTap: () {
            if (titulo == 'Pacientes') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PacientesScreen(usuario: usuario),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Módulo $titulo: pantalla pendiente')),
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colorTema.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icono, color: colorTema, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        descripcion,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios, color: Colors.grey.shade400, size: 16),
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
    final puedeUsuarios = rol == 1;
    final puedePacientes = rol == 1 || rol == 2 || rol == 3;
    final puedeServicios = rol == 1 || rol == 3;

    final nombreRol = switch (rol) {
      1 => 'Administrador',
      2 => 'Operador',
      3 => 'Médico',
      _ => 'Sin rol reconocido',
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==========================================
            // 1. HEADER COMPACTO (Solo Logo, Nombre y Salir)
            // ==========================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 50, bottom: 16, left: 20, right: 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1565C0), Color(0xFF0D47A1)], // Azul oscuro elegante
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Logo (Cruz por ahora) + Nombre de la app
                  Row(
                    children: [
                      const Icon(
                        Icons.local_hospital, 
                        color: Colors.white, 
                        size: 30,
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'MediCertus',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                  // Botón de Cerrar Sesión
                  IconButton(
                    icon: const Icon(Icons.logout, color: Colors.white),
                    tooltip: 'Cerrar sesión',
                    onPressed: () => _cerrarSesion(context),
                  ),
                ],
              ),
            ),

            // ==========================================
            // 2. SECCIÓN DE BIENVENIDA (Separada del Header)
            // ==========================================
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 10),
              child: Row(
                children: [
                  // Avatar del usuario
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: const Color(0xFF1565C0).withOpacity(0.1),
                    child: const Icon(
                      Icons.person, 
                      size: 35, 
                      color: Color(0xFF1565C0),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Textos de bienvenida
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
            ),

            // ==========================================
            // 3. MENÚ DE MÓDULOS
            // ==========================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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

                  if (puedeUsuarios)
                    _crearModulo(
                      context,
                      titulo: 'Usuarios',
                      descripcion: 'Administración de usuarios y accesos',
                      icono: Icons.admin_panel_settings_rounded,
                      colorTema: Colors.deepPurple,
                    ),

                  if (puedePacientes)
                    _crearModulo(
                      context,
                      titulo: 'Pacientes',
                      descripcion: 'Registro y consulta de pacientes',
                      icono: Icons.people_alt_rounded,
                      colorTema: Colors.blue,
                    ),

                  if (puedeServicios)
                    _crearModulo(
                      context,
                      titulo: 'Servicios',
                      descripcion: 'Atenciones médicas y triaje',
                      icono: Icons.medical_services_rounded,
                      colorTema: Colors.teal,
                    ),

                  if (!puedeUsuarios && !puedePacientes && !puedeServicios)
                    const Text('No hay módulos autorizados para este rol.'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}