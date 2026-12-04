import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../domain/entities/receipt_ocr_result.dart';
import '../../domain/services/receipt_ocr_extractor.dart';
import '../../domain/services/auto_classifier_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../transaction/domain/entities/transaction_source.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';

class ReceiptOcrScannerScreen extends ConsumerStatefulWidget {
  const ReceiptOcrScannerScreen({super.key});

  @override
  ConsumerState<ReceiptOcrScannerScreen> createState() => _ReceiptOcrScannerScreenState();
}

class _ReceiptOcrScannerScreenState extends ConsumerState<ReceiptOcrScannerScreen> {
  bool _isProcessing = false;
  File? _imageFile;
  ReceiptOcrResult? _ocrResult;

  final _merchantController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String _selectedCategory = 'Food & Dining';

  @override
  void dispose() {
    _merchantController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source, imageQuality: 85);
    if (pickedFile == null) return;

    setState(() {
      _imageFile = File(pickedFile.path);
      _isProcessing = true;
    });

    try {
      // 1. Upload to Firebase Storage (best effort – OCR runs on-device and must work offline)
      final user = ref.read(currentUserProvider);
      String? imageUrl;
      if (user != null) {
        try {
          final refStorage = FirebaseStorage.instance
              .ref()
              .child('users/${user.uid}/receipts/${DateTime.now().millisecondsSinceEpoch}.jpg');
          await refStorage.putFile(_imageFile!).timeout(const Duration(seconds: 15));
          imageUrl = await refStorage.getDownloadURL();
        } catch (_) {
          imageUrl = null; // offline or Storage not configured: keep the transaction without an image link
        }
      }

      // 2. Run Google ML Kit Text Recognition
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final recognizedText = await textRecognizer.processImage(InputImage.fromFile(_imageFile!));
      await textRecognizer.close();

      // 3. Extract heuristic result
      final result = ReceiptOcrExtractor.extract(recognizedText.text, imageUrl: imageUrl);

      setState(() {
        _ocrResult = result;
        _merchantController.text = result.merchantName;
        _amountController.text = result.totalAmount.toStringAsFixed(0);
        _noteController.text = 'Receipt scanned from ${result.merchantName}';
        if (result.suggestedCategory != null) {
          _selectedCategory = result.suggestedCategory!;
        }
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error processing receipt: $e')),
        );
      }
    }
  }

  Future<void> _saveTransaction() async {
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    final user = ref.read(currentUserProvider);
    final repo = ref.read(transactionRepositoryProvider);

    final tx = TransactionEntity(
      id: '',
      title: _merchantController.text.trim().isNotEmpty ? _merchantController.text.trim() : 'Receipt Expense',
      amountMinor: (amount * 100).toInt(),
      currency: 'VND',
      categoryId: _selectedCategory,
      source: TransactionSource.ocr,
      type: TransactionType.expense,
      date: _ocrResult?.date ?? DateTime.now(),
      note: _noteController.text.trim(),
      payee: _merchantController.text.trim(),
    );

    // Log correction if user modified category
    if (_ocrResult != null && _ocrResult!.suggestedCategory != _selectedCategory) {
      final classifier = AutoClassifierService();
      await classifier.logUserCorrection(_merchantController.text, _selectedCategory);
    }

    await repo.addTransaction(tx, userId: user?.uid);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt transaction saved successfully!')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Receipt'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Capture Receipt'),
                  onPressed: () => _pickImage(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery Picker'),
                  onPressed: () => _pickImage(ImageSource.gallery),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_imageFile != null)
            Container(
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
                image: DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover),
              ),
            )
          else
            Container(
              height: 160,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.receipt_long, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('No receipt captured yet. Take a photo or pick from gallery.', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ),
          if (_isProcessing) ...[
            const SizedBox(height: 30),
            const Center(
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Extracting text & analyzing receipt with OCR...'),
                ],
              ),
            ),
          ] else if (_ocrResult != null) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                const Text('OCR Confidence Score: ', style: TextStyle(fontWeight: FontWeight.bold)),
                Chip(
                  label: Text('${(_ocrResult!.confidenceScore * 100).toStringAsFixed(0)}%'),
                  backgroundColor: _ocrResult!.confidenceScore > 0.7 ? Colors.green.shade100 : Colors.orange.shade100,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _merchantController,
              decoration: const InputDecoration(labelText: 'Merchant Name / Payee', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Total Amount (VND)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(labelText: 'Category (Auto-classified)', border: OutlineInputBorder()),
              items: ['Food & Dining', 'Groceries', 'Transportation', 'Utilities', 'Health', 'Shopping', 'General Expenses']
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCategory = val);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'Note', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.save),
              label: const Text('Save Transaction & Sync Receipt', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              onPressed: _saveTransaction,
            ),
          ],
        ],
      ),
    );
  }
}
