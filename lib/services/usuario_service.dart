import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/usuario.dart';
import 'auth_service.dart';

class UsuarioService {
  final AuthService _authService = AuthService();

  Future<List<Usuario>> obtenerUsuarios() async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/usuarios'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (respuesta.statusCode != 200) throw Exception('Error HTTP ${respuesta.statusCode}');

    final datos = jsonDecode(respuesta.body);
    if (datos['ok'] != true || datos['data'] is! List) throw Exception('Respuesta inválida');

    return (datos['data'] as List).map((u) => Usuario.fromJson(u)).toList();
  }

  Future<Map<String, dynamic>> guardarUsuario(Map<String, dynamic> usuarioData, {int? id}) async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final url = Uri.parse('${AuthService.baseUrl}/api/usuarios${id != null ? '/$id' : ''}');
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

    final respuesta = id == null
        ? await http.post(url, headers: headers, body: jsonEncode(usuarioData)).timeout(const Duration(seconds: 15))
        : await http.put(url, headers: headers, body: jsonEncode(usuarioData)).timeout(const Duration(seconds: 15));

    final datos = jsonDecode(respuesta.body);
    if (respuesta.statusCode >= 300 || datos['ok'] != true) {
      throw Exception(datos['mensaje'] ?? 'Error al guardar usuario');
    }
    return datos;
  }

  Future<void> eliminarUsuario(int id) async {
    final token = await _authService.obtenerToken();
    if (token == null) throw Exception('Sesión no disponible');

    final respuesta = await http.delete(
      Uri.parse('${AuthService.baseUrl}/api/usuarios/$id'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (respuesta.statusCode >= 300) throw Exception('Error al eliminar usuario');
  }
}