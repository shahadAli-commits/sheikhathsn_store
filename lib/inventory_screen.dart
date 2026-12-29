import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'database_helper.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _idCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _catCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();

  String _savedImagePath = '';
  String _reportText = '';
  bool _isBusy = false;

  @override
  void dispose() {
    _idCtrl.dispose();
    _nameCtrl.dispose();
    _catCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(dir.path, 'bag_images'));
    if (!await imagesDir.exists()) await imagesDir.create(recursive: true);
    final destPath = p.join(
      imagesDir.path,
      '${DateTime.now().millisecondsSinceEpoch}_${p.basename(picked.path)}',
    );
    await File(picked.path).copy(destPath);
    if (!mounted) return;
    setState(() => _savedImagePath = destPath);
  }

  void _resetFields() {
    _idCtrl.clear();
    _nameCtrl.clear();
    _catCtrl.clear();
    _priceCtrl.clear();
    _stockCtrl.clear();
    setState(() {
      _savedImagePath = '';
      _reportText = '';
    });
  }

  Future<void> _insert() async {
    if (_isBusy) return;
    final id = _idCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    final price = double.tryParse(_priceCtrl.text.trim());
    final stock = int.tryParse(_stockCtrl.text.trim());
    if (id.isEmpty || name.isEmpty || price == null || stock == null) {
      _msg('Enter valid ID, Name, Price, and Stock');
      return;
    }
    setState(() => _isBusy = true);
    final ok = await DatabaseHelper.instance.insertBag(
      id: id,
      name: name,
      category: _catCtrl.text.trim().isEmpty ? 'Bags' : _catCtrl.text.trim(),
      price: price,
      stock: stock,
      imagePath: _savedImagePath,
    );
    if (!mounted) return;
    setState(() => _isBusy = false);
    _msg(ok ? 'Inserted successfully' : 'Insert failed (duplicate ID?)');
  }

  Future<void> _update() async {
    if (_isBusy) return;
    final id = _idCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    final price = double.tryParse(_priceCtrl.text.trim());
    final stock = int.tryParse(_stockCtrl.text.trim());
    if (id.isEmpty || name.isEmpty || price == null || stock == null) {
      _msg('Enter valid ID, Name, Price, and Stock');
      return;
    }
    setState(() => _isBusy = true);
    final ok = await DatabaseHelper.instance.updateBag(
      id: id,
      name: name,
      category: _catCtrl.text.trim().isEmpty ? 'Bags' : _catCtrl.text.trim(),
      price: price,
      stock: stock,
      imagePath: _savedImagePath,
    );
    if (!mounted) return;
    setState(() => _isBusy = false);
    _msg(ok ? 'Updated successfully' : 'Record not found');
  }

  Future<void> _delete() async {
    if (_isBusy) return;
    final id = _idCtrl.text.trim();
    if (id.isEmpty) {
      _msg('Enter Bag ID to delete');
      return;
    }
    setState(() => _isBusy = true);
    final ok = await DatabaseHelper.instance.deleteBag(id);
    if (!mounted) return;
    setState(() => _isBusy = false);
    _msg(ok ? 'Deleted successfully' : 'Record not found');
  }

  Future<void> _report() async {
    final rows = await DatabaseHelper.instance.getAllBags();
    final buf = StringBuffer();
    for (final r in rows) {
      buf.writeln(
        '${r[DatabaseHelper.colBagId]} | ${r[DatabaseHelper.colBagName]} | ${r[DatabaseHelper.colPrice]} | Stock: ${r[DatabaseHelper.colStock]}',
      );
    }
    if (!mounted) return;
    setState(
          () => _reportText = buf.isEmpty ? 'No bags found.' : buf.toString(),
    );
  }

  Future<void> _calculate() async {
    final rows = await DatabaseHelper.instance.getAllBags();
    int totalUnits = 0;
    double totalValue = 0;
    for (final r in rows) {
      final s = (r[DatabaseHelper.colStock] as int?) ?? 0;
      final pr = (r[DatabaseHelper.colPrice] as num?)?.toDouble() ?? 0;
      totalUnits += s;
      totalValue += s * pr;
    }
    if (!mounted) return;
    setState(
          () => _reportText =
      'Total Stock: $totalUnits | Total Value: ${totalValue.toStringAsFixed(2)}',
    );
  }

  void _msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SheikhathsnStore - Inventory')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            TextField(
              controller: _idCtrl,
              decoration: const InputDecoration(labelText: 'Bag ID'),
            ),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Bag Name'),
            ),
            TextField(
              controller: _catCtrl,
              decoration: const InputDecoration(labelText: 'Category'),
            ),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Price'),
            ),
            TextField(
              controller: _stockCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Stock'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _isBusy ? null : _pickImage,
              child: const Text('Select Bag Image'),
            ),
            if (_savedImagePath.isNotEmpty)
              Image.file(File(_savedImagePath), height: 90),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: _isBusy ? null : _insert,
                  child: const Text('INSERT'),
                ),
                ElevatedButton(
                  onPressed: _isBusy ? null : _update,
                  child: const Text('UPDATE'),
                ),
                ElevatedButton(
                  onPressed: _isBusy ? null : _delete,
                  child: const Text('DELETE'),
                ),
                OutlinedButton(
                  onPressed: _report,
                  child: const Text('REPORT'),
                ),
                OutlinedButton(
                  onPressed: _calculate,
                  child: const Text('CALCULATE'),
                ),
                OutlinedButton(
                  onPressed: _resetFields,
                  child: const Text('RESET'),
                ),
                TextButton(
                  onPressed: () => SystemNavigator.pop(),
                  child: const Text('CLOSE'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_reportText.isNotEmpty) Text(_reportText),
          ],
        ),
      ),
    );
  }
}
