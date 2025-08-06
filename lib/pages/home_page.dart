// Required Dart and Flutter packages
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// Main screen
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  File? _scannedImage; // To store the scanned image
  final ImagePicker _picker = ImagePicker(); // Image picker instance
  bool _isSaving = false; // For showing loading circle

  // Open camera and capture image
  Future<void> _captureImage() async {
    final status = await Permission.camera.request(); // Ask for camera permission
    if (status.isGranted) {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.camera); // Pick image
      if (pickedFile != null) {
        setState(() {
          _scannedImage = File(pickedFile.path); // Save image to variable
        });
      }
    } else {
      _showSnackBar('Camera permission is required.'); // Show error message
    }
  }

  // Create PDF in memory
  Future<Uint8List> _generatePdfBytes() async {
    final pdf = pw.Document(); // Create new PDF
    final image = pw.MemoryImage(_scannedImage!.readAsBytesSync()); // Read image bytes

    pdf.addPage(pw.Page(
      build: (pw.Context context) {
        return pw.Center(child: pw.Image(image)); // Add image to PDF
      },
    ));
    return pdf.save(); // Return PDF bytes
  }

  // Save and share PDF
  Future<void> _savePdf() async {
    if (_scannedImage == null) {
      _showSnackBar('Please scan a document first.'); // If no image
      return;
    }

    setState(() {
      _isSaving = true; // Show loading
    });

    try {
      final pdfBytes = await _generatePdfBytes(); // Create PDF
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'scanned-doc-${DateTime.now().millisecondsSinceEpoch}.pdf', // File name
      );
    } catch (e) {
      _showSnackBar('Failed to save PDF: $e'); // Error
    } finally {
      setState(() {
        _isSaving = false; // Hide loading
      });
    }
  }

  // Share PDF directly
  Future<void> _sharePdf() async {
    if (_scannedImage == null) {
      _showSnackBar('Please scan a document first.'); // If no image
      return;
    }

    setState(() {
      _isSaving = true; // Show loading
    });

    try {
      final pdfBytes = await _generatePdfBytes(); // Create PDF
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'scanned-doc-${DateTime.now().millisecondsSinceEpoch}.pdf', // File name
      );
    } catch (e) {
      _showSnackBar('Failed to share PDF: $e'); // Error
    } finally {
      setState(() {
        _isSaving = false; // Hide loading
      });
    }
  }

  // Reset the scanned image
  void _resetScan() {
    setState(() {
      _scannedImage = null; // Remove image
    });
  }

  // Show message at bottom
  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  // Build UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Scanner'), // App title
      ),
      body: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0), // Padding
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_scannedImage == null)
                    // Show this if no image
                    Container(
                      height: 300,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(child: Text('Scan a document to begin')),
                    )
                  else
                    // Show image preview
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          image: DecorationImage(
                            image: FileImage(_scannedImage!),
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  _buildButtonLayout(), // Show buttons
                ],
              ),
            ),
          ),
          // Show loading circle if saving
          if (_isSaving)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  // Button section
  Widget _buildButtonLayout() {
    if (_scannedImage == null) {
      // If no image, show scan button
      return ElevatedButton.icon(
        onPressed: _captureImage,
        icon: const Icon(Icons.camera_alt_outlined),
        label: const Text('Scan Document'),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 50),
          textStyle: const TextStyle(fontSize: 18),
        ),
      );
    } else {
      // If image is scanned, show save & reset
      return Column(
        children: [
          ElevatedButton.icon(
            onPressed: _savePdf,
            icon: const Icon(Icons.save_alt_outlined),
            label: const Text('Save & Share PDF'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              textStyle: const TextStyle(fontSize: 18),
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _resetScan,
            icon: const Icon(Icons.replay_outlined),
            label: const Text('Scan Another'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey.shade700,
            ),
          )
        ],
      );
    }
  }
}
