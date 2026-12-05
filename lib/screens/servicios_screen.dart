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
  // 'late' promete a Dart que se inicializará antes de usarse (en initState).
  late Future<List<dynamic>> _serviciosFuture;
  String _busqueda = '';

  // Se ejecuta una sola vez al crear la pantalla; ideal para cargas iniciales.
  @override
  void initState() {
    super.initState();
    _cargarServicios();
  }

  void _cargarServicios() {
    _serviciosFuture = _service.obtenerServicios();
  }

  Future<void> _actualizar() async {
    // setState avisa a Flutter que re-dibuje la pantalla con el nuevo Future.
    setState(() { _cargarServicios(); });
    try { await _serviciosFuture; } catch (_) {}
  }

  // --- FORMULARIO DE NUEVO SERVICIO ---
  // Función async que abre un diálogo modal para crear un servicio.
  void _mostrarFormularioNuevoServicio() async {
    // 1. Primero cargamos los pacientes para el dropdown
    List<Paciente> pacientes = [];
    try {
      pacientes = await _pacienteService.obtenerPacientes();
    } catch (e) {
      // 'mounted' verifica que la pantalla siga abierta tras esperar una petición async.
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
    // GlobalKey permite validar el formulario desde fuera del widget Form.
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nuevo Servicio'),
          content: Form(
            key: formKey,
            child: Column(
              // mainAxisSize.min hace que la columna ocupe solo lo necesario dentro del diálogo.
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
                  // padLeft(2, '0') rellena con cero a la izquierda (ej. "5" -> "05").
                  subtitle: Text('${fechaSeleccionada.day}/${fechaSeleccionada.month}/${fechaSeleccionada.year} - ${fechaSeleccionada.hour}:${fechaSeleccionada.minute.toString().padLeft(2, '0')}'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    // showDatePicker y showTimePicker son diálogos nativos asíncronos.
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
                        // Truco de bajo nivel para forzar el repintado del diálogo sin StatefulBuilder.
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
      void _mostrarFormularioEditarServicio(Map<String, dynamic> servicio) async {
    List<Paciente> pacientes = [];
    try {
      pacientes = await _pacienteService.obtenerPacientes();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al cargar pacientes: $e')));
      return;
    }
    
    if (pacientes.isEmpty) return;

    // 1. LIMPIAMOS LA LISTA DE PACIENTES (Evita duplicados de la BD)
    // Se usa un Map por idPaciente para quedarse con un solo registro por ID.
    final Map<int, Paciente> pacientesMap = {};
    for (var p in pacientes) {
      if (p.idPaciente != null) {
        pacientesMap[p.idPaciente!] = p;
      }
    }
    final pacientesLimpios = pacientesMap.values.toList();

    // int.tryParse convierte a int de forma segura sin lanzar error si viene nulo/texto.
    int? idPacienteSeleccionado = int.tryParse(servicio['id_paciente'].toString());

    // Verificamos si el paciente original aún existe en la lista
    final bool pacienteExiste = pacientesLimpios.any((p) => p.idPaciente == idPacienteSeleccionado);
    if (!pacienteExiste) {
      idPacienteSeleccionado = null; // Si fue borrado, forzamos a que elija uno nuevo
    }
    
        DateTime fechaSeleccionada = DateTime.tryParse(servicio['fecha_hora_servicio'].toString()) ?? DateTime.now();
    
    // 1. CONTROLAMOS EL ESTADO (1=Pendiente, 2=Culminado, 0=Anulado)
    int statusSeleccionado = int.tryParse(servicio['flg_status'].toString()) ?? 1;
    
    // Nos aseguramos de que si el estado viene nulo o raro, por defecto sea 1
    if (![1, 2,3].contains(statusSeleccionado)) {
      statusSeleccionado = 1; 
    }

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        // StatefulBuilder da un 'setStateDialog' local para actualizar solo el contenido del modal.
        return StatefulBuilder( 
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Editar Servicio'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      value: idPacienteSeleccionado,
                      decoration: const InputDecoration(labelText: 'Paciente'),
                      hint: const Text('Seleccione un paciente'),
                      items: pacientesLimpios.map((p) {
                        return DropdownMenuItem(
                          value: p.idPaciente,
                          child: Text('${p.nombres} ${p.apePaterno}'.trim(), overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      // Usa setStateDialog (no setState de la pantalla) para refrescar el dropdown dentro del modal.
                      onChanged: (val) => setStateDialog(() => idPacienteSeleccionado = val),
                      validator: (v) => v == null ? 'Debe seleccionar un paciente' : null,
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
                            setStateDialog(() {
                              fechaSeleccionada = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                            });
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 16),
// 3. DROPDOWN DE ESTADO BLINDADO
                    DropdownButtonFormField<int>(
                      value: statusSeleccionado,
                      decoration: const InputDecoration(labelText: 'Estado'),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('Pendiente')),
                        DropdownMenuItem(value: 2, child: Text('Culminado')),
                        DropdownMenuItem(value: 3, child: Text('Anulado')),
                      ],
                      // setStateDialog actualiza el estado solo dentro del AlertDialog.
                      onChanged: (val) => setStateDialog(() => statusSeleccionado = val!),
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
                        final fechaStr = "${fechaSeleccionada.year}-${fechaSeleccionada.month.toString().padLeft(2, '0')}-${fechaSeleccionada.day.toString().padLeft(2, '0')} ${fechaSeleccionada.hour.toString().padLeft(2, '0')}:${fechaSeleccionada.minute.toString().padLeft(2, '0')}:00";
                        
                        await _service.actualizarServicio(
                          int.parse(servicio['id_servicio'].toString()),
                          idPacienteSeleccionado!,
                          fechaStr,
                          statusSeleccionado
                        );
                        if (context.mounted) Navigator.pop(context);
                        _actualizar();
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Servicio actualizado')));
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    }
                  },
                  child: const Text('Actualizar'),
                ),
              ],
            );
          }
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
              // Redibuja la pantalla al escribir para aplicar el filtro en memoria.
              onChanged: (val) => setState(() => _busqueda = val.toLowerCase()),
            ),
          ),
          // Expanded es obligatorio cuando un widget con altura dinámica (ListView) va dentro de Column.
          Expanded(
            // FutureBuilder construye la UI según el estado de una petición asíncrona (_serviciosFuture).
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

                // RefreshIndicator habilita el gesto de deslizar hacia abajo para recargar.
                return RefreshIndicator(
                  onRefresh: _actualizar,
                  // ListView.builder crea solo los elementos visibles en pantalla (mejor rendimiento).
                  child: ListView.builder(
                    padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 90),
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
                                    s['flg_status'] == 2 ? Icons.check_circle : // Culminado (Verde)
                                    (s['flg_status'] == 3 ? Icons.cancel : Icons.access_time_filled), // Anulado (Rojo) / Pendiente (Amarillo)
                                    color: s['flg_status'] == 2 ? Colors.green : 
                                           (s['flg_status'] == 3 ? Colors.red : Colors.orange),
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
                                    onPressed: () => _mostrarFormularioEditarServicio(s), // <-- LLAMAMOS A LA FUNCIÓN NUEVA
                                  ),
                                  // Botón Anular
                                  TextButton.icon(
                                    icon: const Icon(Icons.block, size: 18, color: Colors.grey),
                                    label: const Text('Anular', style: TextStyle(color: Colors.grey)),
                                    onPressed: () async {
                                      // showDialog<bool> espera un valor booleano al cerrar el modal con Navigator.pop.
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
                                      // Navigator.push abre TriajeScreen; .then(...) se ejecuta cuando regresas de esa pantalla.
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => TriajeScreen(
                                            idServicio: s['id_servicio'],
                                            paciente: s['paciente'] ?? 'Paciente',
                                            edad: s['edad']?.toString() ?? '0',
                                            sexo: s['sexo']?.toString() ?? 'M',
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