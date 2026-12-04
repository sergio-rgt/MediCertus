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
  // Anular/Eliminar un servicio
  Future<void> anularServicio(int idServicio) async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.delete(
      Uri.parse('${AuthService.baseUrl}/api/servicios/$idServicio'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (respuesta.statusCode >= 300) {
      throw Exception('Error al anular el servicio');
    }
  }

  // Actualizar un servicio (para el botón Editar)
  Future<void> actualizarServicio(int idServicio, int idPaciente, String fechaHora, int status) async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.put(
      Uri.parse('${AuthService.baseUrl}/api/servicios/$idServicio'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({
        'id_paciente': idPaciente,
        'fecha_hora_servicio': fechaHora,
        'flg_status': status,
      }),
    ).timeout(const Duration(seconds: 15));

    if (respuesta.statusCode >= 300) {
      throw Exception('Error al actualizar el servicio');
    }
  }

  // Guardar Triaje
  Future<Map<String, dynamic>> guardarTriaje(int idServicio, Map<String, dynamic> datos) async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/servicios/$idServicio/triaje'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode(datos),
    ).timeout(const Duration(seconds: 15));

    final resData = jsonDecode(respuesta.body);
    if (respuesta.statusCode >= 300 || resData['ok'] != true) {
      throw Exception(resData['mensaje'] ?? 'Error al guardar triaje');
    }
    return resData;
  }

  // Obtener Orientación Clínica
  Future<Map<String, dynamic>> obtenerOrientacion(Map<String, dynamic> datos) async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/orientacion/triaje'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode(datos),
    ).timeout(const Duration(seconds: 15));

    final resData = jsonDecode(respuesta.body);
    if (respuesta.statusCode >= 300 || resData['ok'] != true) {
      throw Exception(resData['mensaje'] ?? 'Error al generar orientación');
    }
    return resData['data'];
  }

  // Obtener el triaje de un servicio (si ya existe)
  Future<Map<String, dynamic>?> obtenerTriaje(int idServicio) async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/servicios/$idServicio/triaje'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (respuesta.statusCode == 404) return null; // No existe triaje aún
    if (respuesta.statusCode != 200) throw Exception('Error al obtener triaje');

    final resData = jsonDecode(respuesta.body);
    if (resData['ok'] == true && resData['data'] != null) {
      return resData['data'];
    }
    return null;
  }

  // Actualizar un triaje existente (PUT)
  Future<void> actualizarTriaje(int idServicio, Map<String, dynamic> datos) async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.put(
      Uri.parse('${AuthService.baseUrl}/api/servicios/$idServicio/triaje'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode(datos),
    ).timeout(const Duration(seconds: 15));

    if (respuesta.statusCode >= 300) {
      final resData = jsonDecode(respuesta.body);
      throw Exception(resData['mensaje'] ?? 'Error al actualizar triaje');
    }
  }

}
