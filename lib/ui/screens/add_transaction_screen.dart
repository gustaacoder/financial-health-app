import 'package:financial_health_app/core/utils/color_utils.dart';
import 'package:financial_health_app/core/utils/icon_utils.dart';
import 'package:financial_health_app/data/models/category_model.dart';
import 'package:financial_health_app/data/providers/auth_provider.dart';
import 'package:financial_health_app/data/providers/dashboard_provider.dart'; // To refresh dashboard
import 'package:financial_health_app/data/providers/extract_provider.dart'; // Added this import
import 'package:financial_health_app/data/repositories/category_repository.dart';
import 'package:financial_health_app/data/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String _transactionType = 'expense';
  CategoryModel? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  List<CategoryModel> _categories = [];
  bool _isLoadingCategories = true;
  String? _categoryErrorMessage;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _amountController.text = '0.00';
    _fetchCategories();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    setState(() {
      _isLoadingCategories = true;
      _categoryErrorMessage = null;
    });
    try {
      final categoryRepository = Provider.of<CategoryRepository>(context, listen: false);
      _categories = await categoryRepository.getCategories();
      if (_categories.isNotEmpty) {
        _selectedCategory = _categories.first;
      }
    } catch (e) {
      _categoryErrorMessage = 'Falha ao carregar categorias.';
      print('Error fetching categories: $e');
    } finally {
      setState(() {
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: Theme.of(context).colorScheme.primary,
              onPrimary: Colors.white,
              onSurface: Colors.white,
              surface: Theme.of(context).colorScheme.surface,
            ),
            dialogBackgroundColor: Theme.of(context).colorScheme.surface,
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _addTransaction() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, selecione uma categoria.'), backgroundColor: Colors.red),
      );
      return;
    }

    final transactionRepository = Provider.of<TransactionRepository>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
    final extractProvider = Provider.of<ExtractProvider>(context, listen: false);

    if (authProvider.userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro: Usuário não autenticado.'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      final success = await transactionRepository.createTransaction(
        description: _descriptionController.text.isEmpty ? (_selectedCategory?.name ?? 'Transação') : _descriptionController.text,
        amount: double.parse(_amountController.text),
        type: _transactionType,
        date: _selectedDate,
        categoryId: _selectedCategory!.id,
        userId: authProvider.userId!,
      );

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transação adicionada com sucesso!'), backgroundColor: Colors.green),
        );
        await dashboardProvider.fetchDashboardData();
        await extractProvider.fetchAndProcessTransactions();
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Falha ao adicionar transação.'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro: ${e.toString()}'), backgroundColor: Colors.red),
      );
      print('Error adding transaction: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: Text(
          'Adicionar Transação',
          style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.background,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            _buildTypeToggle(),
            const SizedBox(height: 32),
            _buildAmountInput(),
            const SizedBox(height: 32),
            _buildCategorySelector(),
            const SizedBox(height: 32),
            _buildDescriptionInput(),
            const SizedBox(height: 24),
            _buildDateSelector(),
            const SizedBox(height: 48),
            _buildSaveButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildToggleButton('expense', 'Despesa', Icons.remove_circle_outline,
            Theme.of(context).colorScheme.error),
        const SizedBox(width: 16),
        _buildToggleButton('income', 'Receita', Icons.add_circle_outline,
            Theme.of(context).colorScheme.primary),
      ],
    );
  }

  Widget _buildToggleButton(
      String type, String label, IconData icon, Color color) {
    final bool isSelected = _transactionType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _transactionType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: isSelected ? color : Colors.white24),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? color : Colors.white54),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                color: isSelected ? color : Colors.white54,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountInput() {
    return TextFormField(
      controller: _amountController,
      textAlign: TextAlign.center,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: GoogleFonts.inter(
        color: _transactionType == 'income'
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.error,
        fontSize: 48,
        fontWeight: FontWeight.bold,
      ),
      decoration: InputDecoration(
        prefixText: 'R\$ ',
        prefixStyle: GoogleFonts.inter(
          color: _transactionType == 'income'
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.error,
          fontSize: 48,
          fontWeight: FontWeight.bold,
        ),
        border: InputBorder.none,
        hintText: '0.00',
        hintStyle: GoogleFonts.inter(
          color: Colors.white38,
          fontSize: 48,
          fontWeight: FontWeight.bold,
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Insira um valor.';
        }
        if (double.tryParse(value) == null || double.parse(value) <= 0) {
          return 'Valor inválido.';
        }
        return null;
      },
    );
  }

  Widget _buildCategorySelector() {
    if (_isLoadingCategories) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_categoryErrorMessage != null) {
      return Center(
        child: Text(
          _categoryErrorMessage!,
          style: GoogleFonts.inter(color: Colors.red),
        ),
      );
    }
    if (_categories.isEmpty) {
      return Center(
        child: Text(
          'Nenhuma categoria disponível.',
          style: GoogleFonts.inter(color: Colors.white54),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selecione a Categoria',
          style: GoogleFonts.inter(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.0,
          ),
          itemCount: _categories.length,
          itemBuilder: (context, index) {
            final category = _categories[index];
            final bool isSelected = _selectedCategory?.id == category.id;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCategory = category;
                });
              },
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected
                      ? hexToColor(category.color).withOpacity(0.3)
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: isSelected
                        ? hexToColor(category.color)
                        : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      getIconData(category.icon),
                      color: isSelected
                          ? hexToColor(category.color)
                          : Colors.white70,
                      size: 30,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category.name,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        color: isSelected
                            ? hexToColor(category.color)
                            : Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDescriptionInput() {
    return TextFormField(
      controller: _descriptionController,
      style: GoogleFonts.inter(color: Colors.white),
      decoration: InputDecoration(
        labelText: 'Descrição (Opcional)',
        labelStyle: GoogleFonts.inter(color: Colors.white54),
        prefixIcon: Icon(Icons.edit_note, color: Colors.white54),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    return GestureDetector(
      onTap: () => _selectDate(context),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, color: Colors.white54),
            const SizedBox(width: 16),
            Text(
              'Data: ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            const Spacer(),
            Icon(Icons.arrow_drop_down, color: Colors.white54),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return ElevatedButton(
      onPressed: _addTransaction,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
      child: Text(
        'SALVAR TRANSAÇÃO',
        style: GoogleFonts.inter(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }
}
