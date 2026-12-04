import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/paciente.dart';
import '../models/usuario.dart';
import '../services/paciente_service.dart';
import 'paciente_detalle_screen.dart';
import 'paciente_form_screen.dart';

/// PANTALLA: LISTADO DE PACIENTES
///
/// Presenta los pacientes registrados en MediCertus.
///
/// Responsabilidades:
/// - Consultar pacientes mediante PacienteService.
/// - Mostrar información personal y fotografías.
/// - Calcular la edad a partir de la fecha de nacimiento.
/// - Actualizar el listado.
/// - Permitir consultar el detalle de un paciente.
/// - Abrir el formulario para registrar pacientes.
///
/// Los permisos dependen del rol del usuario autenticado.
class PacientesScreen extends StatefulWidget {

  /// Usuario autenticado recibido desde MenuScreen.
  final Usuario usuario;

  const PacientesScreen({
    super.key,
    required this.usuario,
  });

  @override
  State<PacientesScreen> createState() =>
      _PacientesScreenState();
}

/// Administra la carga y actualización de pacientes.
///
/// Utilizamos StatefulWidget porque el listado puede
/// cambiar después de registrar o editar pacientes.
class _PacientesScreenState extends State<PacientesScreen> {

  // =====================================================
  // 1. SERVICIO Y VARIABLES DE ESTADO
  // =====================================================

  /// Servicio encargado de comunicarse con Node.js.
  final PacienteService _pacienteService =
      PacienteService();

  /// Representa el resultado futuro de la consulta.
  late Future<List<Paciente>> _pacientesFuture;

  /// NUEVO: Variable para guardar el texto del buscador.
  String _busqueda = '';


  // =====================================================
  // 2. INICIALIZACIÓN
  // =====================================================

  @override
  void initState() {
    super.initState();
    _cargarPacientes();
  }

  void _cargarPacientes() {
    _pacientesFuture =
        _pacienteService.obtenerPacientes();
  }


  // =====================================================
  // 3. ACTUALIZACIÓN DEL LISTADO
  // =====================================================

  Future<void> _actualizarPacientes() async {
    setState(() {
      _cargarPacientes();
    });

    try {
      await _pacientesFuture;
    } catch (_) {
      // FutureBuilder se encargará de mostrar
      // el mensaje correspondiente al error.
    }
  }


  // =====================================================
  // 4. REGISTRO DE NUEVOS PACIENTES
  // =====================================================

  Future<void> _nuevoPaciente() async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const PacienteFormScreen(),
      ),
    );

    if (!mounted) return;

    if (guardado == true) {
      await _actualizarPacientes();
    }
  }
    Future<void> _eliminarPaciente(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar paciente?'),
        content: const Text('Esta acción no se puede deshacer. Si el paciente tiene servicios registrados, no se podrá borrar.'),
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
        await _pacienteService.eliminarPaciente(id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Paciente eliminado')));
          await _actualizarPacientes();
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // =====================================================
  // 5. FORMATO DE FECHAS
  // =====================================================

  String _formatearFecha(String valor) {
    if (valor.isEmpty) {
      return 'No registrada';
    }

    final fecha = DateTime.tryParse(valor);

    if (fecha == null) {
      return 'Fecha inválida';
    }

    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');

    return '$dia/$mes/${fecha.year}';
  }


  // =====================================================
  // 6. CÁLCULO DE EDAD
  // =====================================================

  String _calcularEdad(String valor) {
    if (valor.isEmpty) {
      return 'No disponible';
    }

    final nacimiento = DateTime.tryParse(valor);

    if (nacimiento == null) {
      return 'No disponible';
    }

    final hoy = DateTime.now();

    if (nacimiento.isAfter(hoy)) {
      return 'No disponible';
    }

    int edad = hoy.year - nacimiento.year;

    if (hoy.month < nacimiento.month ||
        (hoy.month == nacimiento.month && hoy.day < nacimiento.day)) {
      edad--;
    }

    return '$edad años';
  }


  // =====================================================
  // 7. CONSTRUCCIÓN DE LA INTERFAZ
  // =====================================================

  @override
  Widget build(BuildContext context) {

    final rol = int.tryParse(widget.usuario.rol);
    final puedeModificar = rol == 1 || rol == 2;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),

      // ======================================
      // BARRA SUPERIOR
      // ======================================
      appBar: AppBar(
        title: const Text('Pacientes'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar pacientes',
            onPressed: _actualizarPacientes,
          ),
        ],
      ),


      // ======================================
      // LISTADO DE PACIENTES
      // ======================================
      
      // NUEVO: Envolvemos todo en un Column para poner el buscador arriba
      body: Column(
        children: [
          // NUEVO: EL BUSCADOR
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar por nombres o apellidos...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _busqueda = val.toLowerCase()),
            ),
          ),

          // NUEVO: Expanded para que la lista ocupe el resto de la pantalla
          Expanded(
            child: FutureBuilder<List<Paciente>>(
              future: _pacientesFuture,
              builder: (context, snapshot) {

                // ==================================
                // ESTADO DE CARGA
                // ==================================
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                // ==================================
                // ERROR DE CONSULTA
                // ==================================
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 56,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No se pudieron cargar los pacientes',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _actualizarPacientes,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // ==================================
                // RESULTADO DE LA CONSULTA
                // ==================================

                // NUEVO: Cambiamos 'final' por 'var' para poder filtrar
                var pacientes = snapshot.data ?? [];

                // NUEVO: FILTRO DE BÚSQUEDA
                if (_busqueda.isNotEmpty) {
                  pacientes = pacientes.where((p) {
                    final nombreCompleto = '${p.apePaterno} ${p.apeMaterno} ${p.nombres}'.toLowerCase();
                    return nombreCompleto.contains(_busqueda);
                  }).toList();
                }

                // Mostrar mensaje cuando no hay registros.
                if (pacientes.isEmpty) {
                  return const Center(
                    child: Text(
                      'No hay pacientes registrados',
                    ),
                  );
                }

                // ==================================
                // LISTA DE TARJETAS
                // ==================================
                return RefreshIndicator(
                  onRefresh: _actualizarPacientes,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(left: 12, right: 12, top: 12, bottom: 90),
                    itemCount: pacientes.length,
                    itemBuilder: (context, index) {

                      final paciente = pacientes[index];
                      final id = paciente.idPaciente?.toString() ?? '';
                      final paterno = paciente.apePaterno;
                      final materno = paciente.apeMaterno;
                      final nombres = paciente.nombres;
                      final sexo = paciente.sexo;
                      final fechaNacimiento = paciente.fechaNacimiento;
                      final fechaTexto = _formatearFecha(fechaNacimiento);
                      final edadTexto = _calcularEdad(fechaNacimiento);
                      final nombreCompleto = '$paterno $materno, $nombres'.trim();

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(

                          // ==============================
                          // FOTOGRAFÍA DEL PACIENTE
                          // ==============================
                          leading: Builder(
                            builder: (context) {
                              final nombreFoto = paciente.foto?.trim();

                              const sinFoto = CircleAvatar(
                                radius: 26,
                                backgroundColor: Color(0xFFE9F2FF),
                                child: Icon(
                                  Icons.person,
                                  color: Color(0xFF1565C0),
                                ),
                              );

                              if (nombreFoto == null || nombreFoto.isEmpty) {
                                return sinFoto;
                              }

                              return FutureBuilder<Uint8List>(
                                future: _pacienteService.obtenerFoto(nombreFoto),
                                builder: (context, fotoSnapshot) {
                                  if (!fotoSnapshot.hasData || fotoSnapshot.hasError) {
                                    return sinFoto;
                                  }
                                  return CircleAvatar(
                                    radius: 26,
                                    backgroundImage: MemoryImage(fotoSnapshot.data!),
                                  );
                                },
                              );
                            },
                          ),

                          // ==============================
                          // INFORMACIÓN DEL PACIENTE
                          // ==============================
                          title: Text(
                            nombreCompleto,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          subtitle: Text(
                            'ID: $id\n'
                            'Sexo: $sexo\n'
                            'Nacimiento: $fechaTexto\n'
                            'Edad: $edadTexto',
                          ),

                                              trailing: puedeModificar 
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Botón Editar
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.orange),
                                tooltip: 'Editar',
                                onPressed: () async {
                                  // Abrir formulario en modo edición (asumiendo que tu form acepta el paciente)
                                  final editado = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PacienteFormScreen(paciente: paciente), // <-- Le pasamos el paciente
                                    ),
                                  );
                                  if (editado == true) await _actualizarPacientes();
                                },
                              ),
                              // Botón Eliminar
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                tooltip: 'Eliminar',
                                onPressed: () => _eliminarPaciente(paciente.idPaciente!),
                              ),
                            ],
                          )
                        : const Icon(Icons.chevron_right),

                          // ==============================
                          // CONSULTAR DETALLE
                          // ==============================
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PacienteDetalleScreen(
                                  paciente: paciente,
                                  puedeModificar: puedeModificar,
                                ),
                              ),
                            );

                            if (mounted) {
                              await _actualizarPacientes();
                            }
                          },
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


      // ======================================
      // BOTÓN NUEVO PACIENTE
      // ======================================
      // (Este va fuera del body, como propiedad del Scaffold)
      floatingActionButton: puedeModificar
          ? FloatingActionButton(
              tooltip: 'Nuevo paciente',
              onPressed: _nuevoPaciente,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}