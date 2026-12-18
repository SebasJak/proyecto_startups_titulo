import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/auth_provider.dart';
import '../providers/firebase_provider.dart';
import '../providers/theme_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const _prefsDocIdKey = 'simple_user_doc_id';

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _whatsappController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _dniController = TextEditingController();

  bool _isUploading = false;
  bool _isGoogleSigningIn = false;
  bool _hasExistingProfile = false;
  String? _profileDocId;
  String? _savedProfilePicUrl;
  PlatformFile? _pickedFile;

  @override
  void initState() {
    super.initState();
    _loadInitialProfile();
  }

  Future<void> _loadInitialProfile() async {
    final currentUser = ref.read(authNotifierProvider);
    if (currentUser != null) {
      if (currentUser.displayName != null && _nameController.text.isEmpty) {
        _nameController.text = currentUser.displayName!;
      }
      if (currentUser.email != null && _emailController.text.isEmpty) {
        _emailController.text = currentUser.email!;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final targetDocId = currentUser?.uid ?? prefs.getString(_prefsDocIdKey);
    if (targetDocId == null || targetDocId.isEmpty) return;

    _profileDocId = targetDocId;
    try {
      final data = await fetchSimpleUserById(targetDocId);
      if (!mounted || data == null) return;

      setState(() {
        _hasExistingProfile = true;
        if ((data['name'] as String?)?.isNotEmpty == true) {
          _nameController.text = data['name'] as String;
        }
        if ((data['phoneNumber'] as String?)?.isNotEmpty == true) {
          _whatsappController.text = data['phoneNumber'] as String;
        }
        if ((data['email'] as String?)?.isNotEmpty == true) {
          _emailController.text = data['email'] as String;
        }
        if ((data['dni'] as String?)?.isNotEmpty == true) {
          _dniController.text = data['dni'] as String;
        }
        if ((data['profilePicUrl'] as String?)?.isNotEmpty == true) {
          _savedProfilePicUrl = data['profilePicUrl'] as String;
        }
      });
    } catch (e) {
      debugPrint('Could not load saved profile: $e');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _dniController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.pickFiles(type: FileType.image);

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _pickedFile = result.files.first;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al seleccionar imagen: $e')),
        );
      }
    }
  }

  Future<void> _contactSupport() async {
    final whatsappUrl = Uri.parse(
      "whatsapp://send?phone=+51904275799&text=Hola,%20necesito%20soporte%20con%20la%20app%20Avalo",
    );
    final fallbackUrl = Uri.parse(
      "https://wa.me/51904275799?text=Hola,%20necesito%20soporte%20con%20la%20app%20Avalo",
    );

    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl);
      } else if (await canLaunchUrl(fallbackUrl)) {
        await launchUrl(fallbackUrl, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudo abrir WhatsApp para soporte.'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al intentar abrir WhatsApp: $e')),
        );
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isGoogleSigningIn = true;
    });

    try {
      final user =
          await ref.read(authNotifierProvider.notifier).signInWithGoogle();
      if (user != null) {
        if (_nameController.text.isEmpty && user.displayName != null) {
          _nameController.text = user.displayName!;
        }
        if (_emailController.text.isEmpty && user.email != null) {
          _emailController.text = user.email!;
        }
        await _loadInitialProfile();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '¡Conectado exitosamente con Google como ${user.displayName ?? user.email}!',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al iniciar sesión con Google: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGoogleSigningIn = false;
        });
      }
    }
  }

  Future<void> _handleGoogleSignOut() async {
    await ref.read(authNotifierProvider.notifier).signOut();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesión de Google cerrada')),
      );
    }
  }

  Future<void> _submitData(User? currentUser) async {
    final name = _nameController.text.trim();
    final whatsapp = _whatsappController.text.trim();
    final email = _emailController.text.trim();
    final dni = _dniController.text.trim();

    if (name.isEmpty || whatsapp.isEmpty || email.isEmpty || dni.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, completa todos los campos requeridos.'),
        ),
      );
      return;
    }

    if (dni.length != 8 || int.tryParse(dni) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El DNI debe tener exactamente 8 dígitos numéricos.'),
        ),
      );
      return;
    }

    final isUpdating = currentUser != null || _hasExistingProfile;

    setState(() {
      _isUploading = true;
    });

    String? profilePicUrl = _savedProfilePicUrl;

    // 1. Attempt Image Upload to Firebase Storage with a Graceful Fallback
    if (_pickedFile != null && _pickedFile!.path != null) {
      try {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('profile_pics')
            .child(
              '${DateTime.now().millisecondsSinceEpoch}_${_pickedFile!.name}',
            );

        final uploadTask = await storageRef.putFile(File(_pickedFile!.path!));
        profilePicUrl = await uploadTask.ref.getDownloadURL();
      } catch (storageError) {
        debugPrint('Firebase Storage upload failed: $storageError');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Nota: No se pudo subir la foto de perfil, pero se guardarán tus datos.',
              ),
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } else if (profilePicUrl == null && currentUser?.photoURL != null) {
      profilePicUrl = currentUser!.photoURL;
    }

    // 2. Submit or update data in Firestore
    try {
      final targetDocId = currentUser?.uid ?? _profileDocId;
      final savedDocId = await upsertSimpleUserInFirebase(targetDocId, {
        "name": name,
        "phoneNumber": whatsapp,
        "email": email,
        "dni": dni,
        "profilePicUrl": profilePicUrl,
        if (!isUpdating) "createdAt": FieldValue.serverTimestamp(),
        "updatedAt": FieldValue.serverTimestamp(),
      });

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsDocIdKey, savedDocId);

      if (mounted) {
        setState(() {
          _profileDocId = savedDocId;
          _hasExistingProfile = true;
          _savedProfilePicUrl = profilePicUrl;
          _pickedFile = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isUpdating
                  ? '¡Datos actualizados exitosamente!'
                  : '¡Cuenta creada exitosamente!',
            ),
          ),
        );
        ref.invalidate(apiSimpleUsersProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  Widget _buildTextField(
    String label, {
    String? hintText,
    int maxLines = 1,
    required TextEditingController controller,
    bool readOnly = false,
    TextInputType? keyboardType,
    int? maxLength,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return TextField(
      controller: controller,
      maxLines: maxLines,
      readOnly: readOnly,
      keyboardType: keyboardType,
      maxLength: maxLength,
      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38),
        labelStyle: TextStyle(color: theme.primaryColor),
        filled: true,
        fillColor: isDark ? Colors.grey[900] : Colors.grey[200],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        counterText: "",
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentUser = ref.watch(authNotifierProvider);
    final isAccountCreated = currentUser != null || _hasExistingProfile;

    ImageProvider? avatarImage;
    if (_pickedFile != null && _pickedFile!.path != null) {
      avatarImage = FileImage(File(_pickedFile!.path!));
    } else if (_savedProfilePicUrl != null) {
      avatarImage = NetworkImage(_savedProfilePicUrl!);
    } else if (currentUser?.photoURL != null) {
      avatarImage = NetworkImage(currentUser!.photoURL!);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.brightness_6),
            onPressed: () {
              ref.read(themeProvider.notifier).toggleTheme();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 45,
                      backgroundColor: Colors.deepPurple,
                      backgroundImage: avatarImage,
                      child: avatarImage == null
                          ? const Icon(
                              Icons.person,
                              size: 45,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Colors.deepPurple,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_a_photo,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                isAccountCreated ? 'Datos de Usuario' : 'Registro de Usuario',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 1. Nombre Completo
            _buildTextField(
              'Nombre Completo',
              controller: _nameController,
              keyboardType: TextInputType.name,
            ),
            const SizedBox(height: 16),

            // 2. Número de contacto / WhatsApp
            _buildTextField(
              'Número de contacto',
              controller: _whatsappController,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),

            // 3. Correo de contacto
            _buildTextField(
              'Correo de contacto',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),

            // 4. DNI (Perú - 8 dígitos)
            _buildTextField(
              'DNI (Perú - 8 dígitos)',
              controller: _dniController,
              keyboardType: TextInputType.number,
              maxLength: 8,
            ),
            const SizedBox(height: 32),

            // Botón Crear cuenta / Actualizar datos
            _isUploading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: () => _submitData(currentUser),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      isAccountCreated ? 'Actualizar datos' : 'Crear cuenta',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
            const SizedBox(height: 16),

            // Google Auth Button (antes del botón de Soporte y Contacto)
            if (_isGoogleSigningIn)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.0),
                  child: CircularProgressIndicator(color: Colors.redAccent),
                ),
              )
            else if (currentUser == null)
              OutlinedButton.icon(
                onPressed: _handleGoogleSignIn,
                icon: Image.network(
                  'https://developers.google.com/identity/images/g-logo.png',
                  height: 22,
                  width: 22,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.account_circle, color: Colors.redAccent),
                ),
                label: const Text(
                  'Continuar con Google',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? Colors.white : Colors.black87,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(
                    color: isDark ? Colors.white24 : Colors.grey.shade400,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[900] : Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.green.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Image.network(
                      'https://developers.google.com/identity/images/g-logo.png',
                      height: 24,
                      width: 24,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.check_circle, color: Colors.green),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentUser.displayName ?? 'Usuario Google',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            currentUser.email ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white60 : Colors.black54,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _handleGoogleSignOut,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                      ),
                      child: const Text('Salir'),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // Botón Soporte y Contacto (Ayuda y Soporte)
            OutlinedButton.icon(
              onPressed: _contactSupport,
              icon: Icon(Icons.support_agent, color: theme.primaryColor),
              label: Text(
                'Soporte y Contacto',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.primaryColor,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: theme.primaryColor, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
