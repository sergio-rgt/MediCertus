import 'package:flutter/material.dart';
import '../services/servicio_service.dart';

// StatefulWidget porque la pantalla cambia de estado (carga de datos, IMC, orientación).
class TriajeScreen extends StatefulWidget {
  final int idServicio;
  final String paciente;
  final String edad;
  final String sexo; 

  const TriajeScreen({
    super.key, 
    required this.idServicio, 
    required this.paciente, 
    required this.edad,
    required this.sexo, // <-- ESTA ES LA LÍNEA QUE FALTA
  });

  @override
  State<TriajeScreen> createState() => _TriajeScreenState();
}

class _TriajeScreenState extends State<TriajeScreen> {
  final _formKey = GlobalKey<FormState>();
  final ServicioService _service = ServicioService();

  // Controladores: permiten leer y escribir el texto de cada campo del formulario.
  final _tallaController = TextEditingController();
  final _pesoController = TextEditingController();
  final _temperaturaController = TextEditingController();
  final _presionSisController = TextEditingController();
  final _presionDiaController = TextEditingController();
  final _latidosController = TextEditingController();

  bool _cargando = false;
  bool _tieneTriajeExistente = false;
  // El '?' indica que _orientacion puede ser null antes de generar la orientación.
  Map<String, dynamic>? _orientacion;

  // Se ejecuta una sola vez al abrir la pantalla para consultar si ya hay triaje.
  @override
  void initState() {
    super.initState();
    _cargarTriajeExistente();
  }

  Future<void> _cargarTriajeExistente() async {
    try {
      // 'widget.idServicio' accede al dato recibido en TriajeScreen.
      final triaje = await _service.obtenerTriaje(widget.idServicio);
      if (triaje != null) {
        setState(() {
          _tieneTriajeExistente = true;
          _tallaController.text = triaje['talla']?.toString() ?? '';
          _pesoController.text = triaje['peso']?.toString() ?? '';
          _presionSisController.text = triaje['presion_sistolica']?.toString() ?? '';
          _presionDiaController.text = triaje['presion_diastolica']?.toString() ?? '';
          _latidosController.text = triaje['latidos_por_minuto']?.toString() ?? '';
          _temperaturaController.text = triaje['temperatura']?.toString() ?? '';
        });
      }
    } catch (e) {
      debugPrint('No se encontró triaje previo: $e');
    }
  }

  double _calcularImc() {
    final talla = double.tryParse(_tallaController.text) ?? 0;
    final peso = double.tryParse(_pesoController.text) ?? 0;
    if (talla <= 0 || peso <= 0) return 0;
    final tallaMetros = talla > 3 ? talla / 100 : talla; // Si ponen 170, lo pasa a 1.70
    return double.parse((peso / (tallaMetros * tallaMetros)).toStringAsFixed(2));
  }

  Future<void> _guardarTriaje(bool soloOrientar) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);

    // replaceAll(',', '.') normaliza comas decimales para que double.tryParse no falle.
    final talla = double.tryParse(_tallaController.text.replaceAll(',', '.')) ?? 0;
    final peso = double.tryParse(_pesoController.text.replaceAll(',', '.')) ?? 0;
    final pSis = int.tryParse(_presionSisController.text) ?? 0;
    final pDia = int.tryParse(_presionDiaController.text) ?? 0;
    final latidos = int.tryParse(_latidosController.text) ?? 0;
    final temp = double.tryParse(_temperaturaController.text.replaceAll(',', '.')) ?? 0;

    final datos = {
      'talla': talla,
      'peso': peso,
      'presion_sistolica': pSis,
      'presion_diastolica': pDia,
      'latidos_por_minuto': latidos,
      'temperatura': temp,
    };

    try {
      // AQUÍ ESTÁ LA MAGIA: Si ya existe, actualiza. Si no, crea uno nuevo.
      if (_tieneTriajeExistente) {
        await _service.actualizarTriaje(widget.idServicio, datos);
      } else {
        await _service.guardarTriaje(widget.idServicio, datos);
        setState(() => _tieneTriajeExistente = true); // Ahora ya existe en la BD
      }

      if (!soloOrientar) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Triaje guardado con éxito')));
      } else {
        // El operador '...' copia todos los pares de 'datos' y agrega los campos extra.
        final datosOrientacion = {
          ...datos,
          'edad': int.tryParse(widget.edad) ?? 0,
          'sexo': widget.sexo.toUpperCase(), 
          'imc': _calcularImc(),
        };
        
        final resultado = await _service.obtenerOrientacion(datosOrientacion);
        if (mounted) setState(() => _orientacion = resultado);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al procesar: $e')));
    } finally {
      // 'finally' corre siempre al terminar (haya éxito o error) para quitar la carga.
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      appBar: AppBar(
        title: const Text('Registro de Triaje'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tarjeta con datos del paciente
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.person, color: Colors.blue),
                    const SizedBox(width: 12),
                    // Expanded hace que el texto use el ancho restante y no cause desbordamiento.
                    Expanded(
                      child: Text(
                        '${widget.paciente}  |  Edad: ${widget.edad} años  |  Sexo: ${widget.sexo}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        softWrap: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Formulario
            Form(
              key: _formKey,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _campoNumerico('Talla (cm)', _tallaController)),
                      const SizedBox(width: 12),
                      Expanded(child: _campoNumerico('Peso (kg)', _pesoController)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('IMC (Auto)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                              decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(4)),
                              child: Text(_calcularImc() > 0 ? '${_calcularImc()}' : '-'),
                            )
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _campoNumerico('Presión Sistólica', _presionSisController)),
                      const SizedBox(width: 12),
                      Expanded(child: _campoNumerico('Presión Diastólica', _presionDiaController)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _campoNumerico('Latidos x min', _latidosController)),
                      const SizedBox(width: 12),
                      Expanded(child: _campoNumerico('Temperatura (°C)', _temperaturaController)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Botones
                  // Wrap acomoda los botones en fila y salta a la siguiente línea si no caben.
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      ElevatedButton(
                        // Al pasar null a onPressed, Flutter deshabilita el botón automáticamente.
                        onPressed: _cargando ? null : () => _guardarTriaje(false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1565C0),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        child: _cargando
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text('Guardar triaje'),
                      ),
                      OutlinedButton(
                        onPressed: _cargando ? null : () => _guardarTriaje(true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1565C0),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        child: const Text('Generar orientación preliminar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Resultados de Orientación
            // '...[' desempaqueta varios widgets dentro de la Column solo si _orientacion no es null.
            if (_orientacion != null) ...[
              const SizedBox(height: 30),
              const Text(
                'RESULTADO PRELIMINAR DE ORIENTACIÓN CLÍNICA',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 13, letterSpacing: 1.1),
              ),
              const SizedBox(height: 12),
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // --- FILA SUPERIOR: NIVEL Y CONCLUSIÓN ---
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // El '!' afirma que _orientacion no es null en este punto.
                          _etiquetaEstado('Nivel global', _orientacion!['nivel_global']),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Conclusión', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                const SizedBox(height: 4),
                                Text(
                                  _orientacion!['conclusion'],
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                ),
                              ],
                            ),
                          )
                        ],
                      ),
                      
                      const Divider(height: 30),

                     // --- HALLAZGOS DETECTADOS ---
                      const Text('Hallazgos detectados', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 8),
                      
                      if ((_orientacion!['hallazgos'] as List).isEmpty)
                        const Text('No hay hallazgos para mostrar.')
                      else
                        // 'as List' trata el dato dinámico como lista; '.map' transforma cada elemento en un widget.
                        ...(_orientacion!['hallazgos'] as List).map((h) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(h['nombre_regla'] ?? 'Hallazgo', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                      const SizedBox(height: 4),
                                      Text('Campo: ${h['campo']} | Valor: ${h['valor_detectado']}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _getColorSeveridad(h['severidad']),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    h['severidad'].toString().toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                )
                              ],
                            ),
                          );
                        }),

                      const SizedBox(height: 16),

                      // --- RECOMENDACIONES ---
                      const Text('Recomendaciones', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 8),
                      
                      if ((_orientacion!['hallazgos'] as List).isEmpty)
                        const Text('No hay recomendaciones generadas.')
                      else
                        ...(_orientacion!['hallazgos'] as List).map((h) {
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF9FAFB), // Fondo gris muy claro
                              border: Border.all(color: Colors.grey.shade200),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              h['recomendacion'] ?? 'Sin recomendación adicional.',
                              style: const TextStyle(fontSize: 13),
                            ),
                          );
                        }),

                      const SizedBox(height: 16),

                      // --- AVISO IMPORTANTE ---
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7), // Color amarillo pastel
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: const Text(
                          'Importante: este resultado no reemplaza el diagnóstico médico profesional.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF92400E), fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            ]
          ],
        ),
      ),
    );
  }

  // Helper reutilizable para crear campos numéricos con validación y recálculo en vivo.
  Widget _campoNumerico(String label, TextEditingController controller) {
    
    return TextFormField(
      controller: controller,
      // Teclado numérico con soporte para decimales.
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: (v) => v == null || v.isEmpty ? 'Requerido' : null,
      // '_' ignora el texto recibido; setState redibuja la pantalla para refrescar el IMC.
      onChanged: (_) => setState(() {}), // Para actualizar el IMC en tiempo real
      
    );
    
  }
  // 2. Tu función de colores, va AFUERA de la anterior
  // El '?.' evita error si 'severidad' es null antes de pasar a minúsculas.
  Color _getColorSeveridad(String? severidad) {
    switch (severidad?.toLowerCase()) {
      case 'alta': 
        return Colors.red.shade700;
      case 'media': 
        return Colors.orange.shade700;
      case 'baja': 
        return Colors.yellow.shade700;
      default: 
        return Colors.grey;
    }
  }




  // Dibuja una insignia (badge) con color según el nivel global de orientación.
  Widget _etiquetaEstado(String label, String valor) {
    Color color = Colors.grey;
    if (valor == 'alta') color = Colors.red;
    if (valor == 'media') color = Colors.orange;
    if (valor == 'baja') color = Colors.yellow.shade700;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
          child: Text(valor.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
        )
      ],
    );
  }
}