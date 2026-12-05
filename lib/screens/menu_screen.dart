import 'package:flutter/material.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import 'pacientes_screen.dart';
import 'usuarios_screen.dart';
import 'servicios_screen.dart';

// Pantalla principal del menú; no guarda estado interno (StatelessWidget).
class MenuScreen extends StatelessWidget {
  final Usuario usuario; // Datos del usuario autenticado (nombre, rol, código).

  const MenuScreen({super.key, required this.usuario});

  // Borra el token JWT guardado y vuelve a la pantalla inicial ('/').
  Future<void> _cerrarSesion(BuildContext context) async {
    try {
      await AuthService().eliminarToken();
      if (!context.mounted) return; // Evita usar context si la pantalla ya se cerró.
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cerrar la sesión')),
      );
    }
  }

  // Widget reutilizable para dibujar cada tarjeta de módulo del menú.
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
          onTap: onTap, // Acción al tocar la tarjeta (navegar al módulo).
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Ícono del módulo con fondo suave del color del tema.
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorTema.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icono, color: colorTema, size: 30),
                ),
                const SizedBox(width: 20),
                // Título y descripción del módulo.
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
    // Convierte el rol a entero para validar permisos (1: Admin, 2: Operador, 3: Médico).
    final rol = int.tryParse(usuario.rol);

    // Reglas de acceso por rol.
    final puedeUsuarios = rol == 1;
    final puedePacientes = rol == 1 || rol == 2 || rol == 3;
    final puedeServicios = rol == 1 || rol == 3;

    // Etiqueta legible del rol para mostrar en pantalla.
    final nombreRol = switch (rol) {
      1 => 'Administrador',
      2 => 'Operador',
      3 => 'Médico',
      _ => 'Sin rol',
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),

      // Barra superior con título y botón para cerrar sesión.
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

      // Contenido desplazable con encabezado de usuario y tarjetas de módulos.
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Encabezado con datos del usuario activo.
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

              // Tarjetas visibles según los permisos del rol.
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

              // Aviso si el rol no tiene ningún módulo habilitado.
              if (!puedeUsuarios && !puedePacientes && !puedeServicios)
                const Text('No hay módulos autorizados para este rol.'),
            ],
          ),
        ),
      ),
    );
  }
}