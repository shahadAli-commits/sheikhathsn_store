import 'dart:io';
import 'package:flutter/material.dart';
import 'database_helper.dart';

class CustomerShopScreen extends StatefulWidget {
  const CustomerShopScreen({super.key});

  @override
  State<CustomerShopScreen> createState() => _CustomerShopScreenState();
}

class _CustomerShopScreenState extends State<CustomerShopScreen> {
  List<BagRow> _bags = [];
  String? _selectedBagId;
  final _qtyCtrl = TextEditingController(text: '1');
  double _cartTotal = 0;
  bool _isCheckingOut = false;

  @override
  void initState() {
    super.initState();
    _loadBags();
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  BagRow? get _selectedBag {
    if (_selectedBagId == null) return null;
    for (final b in _bags) {
      if (b[DatabaseHelper.colBagId].toString() == _selectedBagId) return b;
    }
    return null;
  }

  Future<void> _loadBags() async {
    final rows = await DatabaseHelper.instance.getAllBags();
    if (!mounted) return;
    setState(() {
      _bags = rows;
      if (rows.isEmpty) {
        _selectedBagId = null;
      } else if (_selectedBagId == null ||
          !rows.any(
                (r) => r[DatabaseHelper.colBagId].toString() == _selectedBagId,
          )) {
        _selectedBagId = rows.first[DatabaseHelper.colBagId].toString();
      }
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _checkout() async {
    if (_isCheckingOut) return;
    final bag = _selectedBag;
    if (bag == null) return;

    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final stock = (bag[DatabaseHelper.colStock] as int?) ?? 0;
    final price = (bag[DatabaseHelper.colPrice] as num?)?.toDouble() ?? 0;

    if (qty <= 0 || qty > stock) {
      _showMessage('Invalid or excessive quantity');
      return;
    }

    setState(() => _isCheckingOut = true);

    final updated = await DatabaseHelper.instance.updateBag(
      id: bag[DatabaseHelper.colBagId].toString(),
      name: bag[DatabaseHelper.colBagName].toString(),
      category: bag[DatabaseHelper.colCategory].toString(),
      price: price,
      stock: stock - qty,
      imagePath: (bag[DatabaseHelper.colImageUri] ?? '').toString(),
    );

    if (!mounted) return;
    setState(() => _isCheckingOut = false);

    if (!updated) {
      _showMessage('Could not update stock. Please try again.');
      return;
    }

    setState(() {
      _cartTotal += price * qty;
      _qtyCtrl.text = '1';
    });

    await _loadBags();
    if (!mounted) return;
    _showMessage('Checkout completed and stock updated');
  }

  @override
  Widget build(BuildContext context) {
    final bag = _selectedBag;
    final imgPath = (bag?[DatabaseHelper.colImageUri] ?? '').toString();

    return Scaffold(
      appBar: AppBar(title: const Text('SheikhathsnStore - Shop')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            if (_bags.isEmpty)
              const Text('No bags available in store.')
            else
              DropdownButton<String>(
                isExpanded: true,
                value: _selectedBagId,
                items: _bags
                    .map(
                      (b) => DropdownMenuItem<String>(
                    value: b[DatabaseHelper.colBagId].toString(),
                    child: Text(
                      '${b[DatabaseHelper.colBagName]} - ${b[DatabaseHelper.colPrice]} (Stock: ${b[DatabaseHelper.colStock]})',
                    ),
                  ),
                )
                    .toList(),
                onChanged: (val) => setState(() => _selectedBagId = val),
              ),
            if (imgPath.isNotEmpty && File(imgPath).existsSync())
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Image.file(File(imgPath), height: 120),
              ),
            TextField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Quantity'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isCheckingOut ? null : _checkout,
              child: Text(_isCheckingOut ? 'Processing...' : 'Checkout'),
            ),
            const SizedBox(height: 12),
            Text('Total Paid: ${_cartTotal.toStringAsFixed(2)}'),
          ],
        ),
      ),
    );
  }
}
