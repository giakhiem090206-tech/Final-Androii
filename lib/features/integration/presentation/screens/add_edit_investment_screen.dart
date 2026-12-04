import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/asset_type.dart';
import '../../domain/entities/investment_entity.dart';
import '../providers/investment_providers.dart';

class AddEditInvestmentScreen extends ConsumerStatefulWidget {
  const AddEditInvestmentScreen({super.key});

  @override
  ConsumerState<AddEditInvestmentScreen> createState() => _AddEditInvestmentScreenState();
}

class _AddEditInvestmentScreenState extends ConsumerState<AddEditInvestmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _symbolController = TextEditingController();
  final _quantityController = TextEditingController();
  final _priceController = TextEditingController();
  final _notesController = TextEditingController();
  AssetType _selectedType = AssetType.stock;

  @override
  void dispose() {
    _nameController.dispose();
    _symbolController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _saveInvestment() {
    if (_formKey.currentState!.validate()) {
      final qty = double.parse(_quantityController.text);
      final price = double.parse(_priceController.text);

      final newInvestment = InvestmentEntity(
        id: 'inv_${DateTime.now().millisecondsSinceEpoch}',
        name: _nameController.text.trim(),
        symbol: _symbolController.text.trim().toUpperCase(),
        type: _selectedType,
        currentPrice: price,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        lastUpdated: DateTime.now(),
        lots: [
          InvestmentLotEntity(
            id: 'lot_${DateTime.now().millisecondsSinceEpoch}',
            buyDate: DateTime.now(),
            quantity: qty,
            costBasisPerUnit: price,
          ),
        ],
      );

      ref.read(investmentsProvider.notifier).addInvestment(newInvestment);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Investment Lot'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            DropdownButtonFormField<AssetType>(
              value: _selectedType,
              decoration: const InputDecoration(labelText: 'Asset Type', border: OutlineInputBorder()),
              items: AssetType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type.displayName),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedType = val);
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Asset Name (e.g. Apple, Bitcoin)', border: OutlineInputBorder()),
              validator: (v) => v == null || v.isEmpty ? 'Please enter asset name' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _symbolController,
              decoration: const InputDecoration(labelText: 'Symbol (e.g. AAPL, BTC, SJC)', border: OutlineInputBorder()),
              validator: (v) => v == null || v.isEmpty ? 'Please enter symbol' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _quantityController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Quantity', border: OutlineInputBorder()),
              validator: (v) {
                if (v == null || double.tryParse(v) == null || double.parse(v) <= 0) {
                  return 'Please enter valid quantity';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Cost Basis / Current Price per Unit (VND)', border: OutlineInputBorder()),
              validator: (v) {
                if (v == null || double.tryParse(v) == null || double.parse(v) <= 0) {
                  return 'Please enter valid price';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes (Optional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saveInvestment,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
              child: const Text('Save Investment', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
