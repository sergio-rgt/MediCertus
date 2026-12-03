import 'package:flutter/material.dart';
import '../services/servicio_service.dart';
import '../services/paciente_service.dart';
import '../models/paciente.dart';
import 'triaje_screen.dart';  

class ServiciosScreen extends StatefulWidget {
  const ServiciosScreen({super.key});

  @override
  State<ServiciosScreen> createState() => _ServiciosScreenState();
}

class _ServiciosScreenState extends State<ServiciosScreen> {
  final ServicioService _service = ServicioService();
  final PacienteService _pacienteService = PacienteService();
  late Future<List<dynamic>> _serviciosFuture;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _cargarServicios();
  }

  void _cargarServicios() {
    _serviciosFuture = _service.obtenerServicios();
  }

  Future<void> _actualizar() async {
    setState(() { _cargarServicios(); });
    try { await _serviciosFuture; } catch (_) {}
  }

  // --- FORMULARIO DE NUEVO SERVICIO ---
  void _mostrarFormularioNuevoServicio() async {
    // 1. Primero cargamos los pacientes para el dropdown
    List<Paciente> pacientes = [];
    try {
      pacientes = await _pacienteService.obtenerPacientes();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al cargar pacientes: $e')));
      return;
    }

    if (pacientes.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Debe registrar un paciente primero')));
      return;
    }

    if (!mounted) return;

    int? idPacienteSeleccionado;
    DateTime fechaSeleccionada = DateTime.now();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nuevo Servicio'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(labelText: 'Seleccione Paciente'),
                  items: pacientes.map((p) {
                    return DropdownMenuItem(
                      value: p.idPaciente,
                      child: Text('${p.nombres} ${p.apePaterno}'.trim(), overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (val) => idPacienteSeleccionado = val,
                  validator: (v) => v == null ? 'Requerido' : null,
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('Fecha y Hora'),
                  subtitle: Text('${fechaSeleccionada.day}/${fechaSeleccionada.month}/${fechaSeleccionada.year} - ${fechaSeleccionada.hour}:${fechaSeleccionada.minute.toString().padLeft(2, '0')}'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: fechaSeleccionada,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      if (!context.mounted) return;
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(fechaSeleccionada),
                      );
                      if (time != null) {
                        fechaSeleccionada = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                        (context as Element).markNeedsBuild(); // Refresca el diálogo
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
                    // Formatear fecha como 'YYYY-MM-DD HH:MM:SS'
                    final fechaStr = "${fechaSeleccionada.year}-${fechaSeleccionada.month.toString().padLeft(2, '0')}-${fechaSeleccionada.day.toString().padLeft(2, '0')} ${fechaSeleccionada.hour.toString().padLeft(2, '0')}:${fechaSeleccionada.minute.toString().padLeft(2, '0')}:00";
                    
                    await _service.crearServicio(idPacienteSeleccionado!, fechaStr);
                    if (context.mounted) Navigator.pop(context);
                    _actualizar();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Servicio creado')));
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      appBar: AppBar(
        title: const Text('Servicios Médicos'),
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
                hintText: 'Buscar por paciente o ID de servicio...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              onChanged: (val) => setState(() => _busqueda = val.toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: _serviciosFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));

                var servicios = snapshot.data ?? [];
                
                // FILTRADO
                if (_busqueda.isNotEmpty) {
                  servicios = servicios.where((s) {
                    final paciente = (s['paciente'] ?? '').toString().toLowerCase();
                    final idServicio = s['id_servicio'].toString();
                    return paciente.contains(_busqueda) || idServicio.contains(_busqueda);
                  }).toList();
                }

                if (servicios.isEmpty) return const Center(child: Text('No se encontraron servicios'));

                return RefreshIndicator(
                  onRefresh: _actualizar,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: servicios.length,
                    itemBuilder: (context, index) {
                      final s = servicios[index];
                      final fecha = DateTime.tryParse(s['fecha_hora_servicio'] ?? '');
                      final fechaTexto = fecha != null 
                          ? '${fecha.day}/${fecha.month}/${fecha.year} ${fecha.hour}:${fecha.minute.toString().padLeft(2, '0')}'
                          : 'Fecha inválida';

                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // FILA SUPERIOR (Datos del servicio)
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: Colors.teal.shade50, borderRadius: BorderRadius.circular(12)),
                                    child: const Icon(Icons.medical_services, color: Colors.teal),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(s['paciente'] ?? 'Paciente Desconocido', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        Text('ID Servicio: ${s['id_servicio']}\nFecha: $fechaTexto\nEdad: ${s['edad']} años', style: const TextStyle(fontSize: 13, color: Colors.black54)),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    s['flg_status'] == 1 ? Icons.check_circle : Icons.cancel,
                                    color: s['flg_status'] == 1 ? Colors.green : Colors.red,
                                  ),
                                ],
                              ),
                              const Divider(),
                              // FILA INFERIOR (Botones de Acción)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  // Botón Editar
                                  TextButton.icon(
                                    icon: const Icon(Icons.edit, size: 18, color: Colors.orange),
                                    label: const Text('Editar', style: TextStyle(color: Colors.orange)),
                                    onPressed: () {
                                      // Aquí llamaremos a la pantalla de editar después
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Editar pendiente de implementar')));
                                    },
                                  ),
                                  // Botón Anular
                                  TextButton.icon(
                                    icon: const Icon(Icons.block, size: 18, color: Colors.grey),
                                    label: const Text('Anular', style: TextStyle(color: Colors.grey)),
                                    onPressed: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('¿Anular servicio?'),
                                          content: const Text('Esta acción no se puede deshacer.'),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                                            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Anular')),
                                          ],
                                        ),
                                      );
                                      if (confirm == true) {
                                        try {
                                          await _service.anularServicio(s['id_servicio']);
                                          _actualizar();
                                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Servicio anulado')));
                                        } catch (e) {
                                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                                        }
                                      }
                                    },
                                  ),
                                  // Botón Triaje
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.monitor_heart, size: 18),
                                    label: const Text('Triaje'),
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => TriajeScreen(
                                            idServicio: s['id_servicio'],
                                            paciente: s['paciente'] ?? 'Paciente',
                                            edad: s['edad']?.toString() ?? '0',
                                          ),
                                        ),
                                      ).then((_) => _actualizar()); // Recargar al volver
                                    },
                                  ),
                                ],
                              )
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
        onPressed: _mostrarFormularioNuevoServicio,
        child: const Icon(Icons.add),
      ),
    );
  }
}