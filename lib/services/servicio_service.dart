import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class ServicioService {
  final AuthService _authService = AuthService();

  Future<List<dynamic>> obtenerServicios() async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/servicios'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (respuesta.statusCode != 200) throw Exception('Error HTTP ${respuesta.statusCode}');

    final datos = jsonDecode(respuesta.body);
    if (datos['ok'] != true || datos['data'] is! List) throw Exception('Respuesta inválida');

    return datos['data'] as List;
  }

    Future<Map<String, dynamic>> crearServicio(int idPaciente, String fechaHora) async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/servicios'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({
        'id_paciente': idPaciente,
        'fecha_hora_servicio': fechaHora,
        'flg_status': 1,
      }),
    ).timeout(const Duration(seconds: 15));

    final datos = jsonDecode(respuesta.body);
    if (respuesta.statusCode >= 300 || datos['ok'] != true) {
      throw Exception(datos['mensaje'] ?? 'Error al crear servicio');
    }
    return datos;
  }
}
