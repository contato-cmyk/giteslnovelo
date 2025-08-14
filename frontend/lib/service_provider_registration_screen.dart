import 'package:flutter/material.dart';
import './services/service_provider_service.dart';

class ServiceProviderRegistrationScreen extends StatefulWidget {
  const ServiceProviderRegistrationScreen({Key? key}) : super(key: key);

  @override
  _ServiceProviderRegistrationScreenState createState() => _ServiceProviderRegistrationScreenState();
}

class _ServiceProviderRegistrationScreenState extends State<ServiceProviderRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _companyNameController = TextEditingController();
  final _cnpjController = TextEditingController();
  final _specialtiesController = TextEditingController();
  final _certificationsController = TextEditingController();
  final _serviceProviderService = ServiceProviderService();

  void _register() async {
    if (_formKey.currentState!.validate()) {
      final specialties = _specialtiesController.text.split(',').map((s) => s.trim()).toList();
      final certifications = _certificationsController.text.split(',').map((s) => s.trim()).toList();

      final result = await _serviceProviderService.registerServiceProvider(
        _companyNameController.text,
        _cnpjController.text,
        specialties,
        certifications,
      );

      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Prestador de serviço registrado com sucesso!')),
        );
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao registrar: ${result['error']}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cadastro de Prestador de Serviço'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _companyNameController,
                decoration: const InputDecoration(labelText: 'Nome da Empresa'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor, insira o nome da empresa';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _cnpjController,
                decoration: const InputDecoration(labelText: 'CNPJ'),
              ),
              TextFormField(
                controller: _specialtiesController,
                decoration: const InputDecoration(labelText: 'Especialidades (separadas por vírgula)'),
              ),
              TextFormField(
                controller: _certificationsController,
                decoration: const InputDecoration(labelText: 'Certificações (separadas por vírgula)'),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _register,
                child: const Text('Registrar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
