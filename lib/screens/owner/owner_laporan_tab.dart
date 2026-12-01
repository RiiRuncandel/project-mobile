import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../models/transaction_model.dart';
import '../../services/app_data_store.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/bouncy_tap.dart';

class OwnerLaporanTab extends StatefulWidget {
  const OwnerLaporanTab({super.key});

  @override
  State<OwnerLaporanTab> createState() => _OwnerLaporanTabState();
}

class _OwnerLaporanTabState extends State<OwnerLaporanTab> {
  String _selectedPeriode = 'Harian';
  DateTime _selectedDate = DateTime.now();
  bool _isExporting = false;

  static const List<String> _monthNames = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  String get _formattedDate {
    return '${_selectedDate.day} ${_monthNames[_selectedDate.month - 1]} ${_selectedDate.year}';
  }

  ///Label periode lengkap untuk ditampilkan pada kartu & PDF
  String get _periodeDisplayLabel {
    if (_selectedPeriode == 'Harian') {
      return _formattedDate;
    } else if (_selectedPeriode == 'Mingguan') {
      final startOfWeek = _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 6));
      return '${startOfWeek.day} ${_monthNames[startOfWeek.month - 1]} - ${endOfWeek.day} ${_monthNames[endOfWeek.month - 1]} ${endOfWeek.year}';
    } else {
      return '${_monthNames[_selectedDate.month - 1]} ${_selectedDate.year}';
    }
  }

  /// Parsing string waktu (format ISO APILearn, "Hari Ini", maupun format Indonesia) ke DateTime
  DateTime _parseTanggal(String? rawWaktu) {
    final now = DateTime.now();
    if (rawWaktu == null || rawWaktu.trim().isEmpty) return now;

    final trimmed = rawWaktu.trim();
    if (trimmed.toLowerCase().startsWith('hari ini')) {
      return DateTime(now.year, now.month, now.day);
    }

    // 1. Cek format ISO / SQL dari APILearn (misal: "2026-11-28 16:04:00" atau "2026-11-28")
    final isoParsed = DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
    if (isoParsed != null) {
      return DateTime(isoParsed.year, isoParsed.month, isoParsed.day);
    }

    // 2. Cek format Indonesia (misal: "19 November 2026 - 10:24" atau "19 November 2026")
    final parts = trimmed.split(' ');
    if (parts.length >= 3) {
      final day = int.tryParse(parts[0]);
      final monthIndex = _monthNames.indexWhere(
            (m) => m.toLowerCase() == parts[1].toLowerCase(),
      );
      final year = int.tryParse(parts[2]);
      if (day != null && monthIndex != -1 && year != null) {
        return DateTime(year, monthIndex + 1, day);
      }
    }

    return DateTime(now.year, now.month, now.day);
  }

  /// Cek apakah tanggal item masuk dalam periode Harian / Mingguan / Bulanan dari _selectedDate
  bool _isSesuaiPeriode(DateTime itemDate) {
    final target = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final current = DateTime(itemDate.year, itemDate.month, itemDate.day);

    if (_selectedPeriode == 'Harian') {
      return current.year == target.year &&
          current.month == target.month &&
          current.day == target.day;
    } else if (_selectedPeriode == 'Mingguan') {
      // Rentang Senin (weekday 1) sampai Minggu (weekday 7) pada minggu _selectedDate
      final startOfWeek = target.subtract(Duration(days: target.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 6));
      return !current.isBefore(startOfWeek) && !current.isAfter(endOfWeek);
    } else {
      // Bulanan
      return current.year == target.year && current.month == target.month;
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _showTambahPengeluaranDialog() {
    final judulCtrl = TextEditingController();
    final nominalCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Catat Pengeluaran Operasional'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: judulCtrl,
              decoration: const InputDecoration(labelText: 'Keperluan', hintText: 'Misal: Sabun Cuci Salju'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nominalCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Nominal (Rp)', hintText: '50000'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final nominal = int.tryParse(nominalCtrl.text.replaceAll('.', '')) ?? 0;
              if (judulCtrl.text.trim().isEmpty || nominal <= 0) return;

              final current = List<ExpenseItem>.from(AppDataStore.expenses.value);
              current.insert(0, {
                'judul': judulCtrl.text.trim(),
                'nominal': nominal,
                'waktu': _formattedDate,
              });
              AppDataStore.expenses.value = current;
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF14B8A6), foregroundColor: Colors.white),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<Uint8List> _buildPdfBytes({
    required List<TransactionModel> validTrx,
    required List<ExpenseItem> expList,
    required int totalPendapatan,
    required int totalPengeluaran,
  }) async {
    final doc = pw.Document();
    final labaBersih = totalPendapatan - totalPengeluaran;
    final namaOwner = AppDataStore.currentUser?['nama_user']?.toString() ?? 'Owner MotoWash';

    final tealPrimary = PdfColor.fromHex('#0F766E');
    final navyDark = PdfColor.fromHex('#0D2847');
    final lightBg = PdfColor.fromHex('#F0FDFA');
    final borderGrey = PdfColor.fromHex('#CBD5E1');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context ctx) => [
          // Header Dokumen
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: navyDark,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'MOTOWASH POS',
                      style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Sistem Kasir & Manajemen Cuci Motor',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 10),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'LAPORAN KEUANGAN ${_selectedPeriode.toUpperCase()}',
                      style: pw.TextStyle(color: PdfColor.fromHex('#2DD4BF'), fontSize: 11, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Periode: $_periodeDisplayLabel',
                      style: const pw.TextStyle(color: PdfColors.white, fontSize: 10),
                    ),
                    pw.Text(
                      'Dicetak oleh: $namaOwner',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // Ringkasan Keuangan
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: lightBg,
              border: pw.Border.all(color: tealPrimary, width: 1),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              children: [
                _pdfSummaryRow('Total Transaksi Valid', '${validTrx.length} Transaksi'),
                pw.SizedBox(height: 4),
                _pdfSummaryRow('Total Pendapatan Kotor', formatRupiah(totalPendapatan)),
                pw.SizedBox(height: 4),
                _pdfSummaryRow('Total Pengeluaran Operasional', '- ${formatRupiah(totalPengeluaran)}'),
                pw.Divider(color: tealPrimary),
                _pdfSummaryRow('LABA BERSIH (NET PROFIT)', formatRupiah(labaBersih), isBold: true, color: tealPrimary),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Bagian 1: Tabel Transaksi Valid
          pw.Text('1. Rincian Transaksi Masuk', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: navyDark)),
          pw.SizedBox(height: 8),
          validTrx.isEmpty
              ? pw.Text('Tidak ada transaksi valid pada periode ini.', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600))
              : pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
            headerDecoration: pw.BoxDecoration(color: navyDark),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            border: pw.TableBorder.all(color: borderGrey, width: 0.5),
            headers: ['Antrean', 'Pelanggan', 'Plat Nomor', 'Layanan', 'Metode', 'Status', 'Nominal'],
            data: validTrx.map((t) => [
              t.antrean,
              t.nama,
              t.nopol,
              t.layanan,
              t.metode,
              t.status,
              formatRupiah(t.harga),
            ]).toList(),
          ),
          pw.SizedBox(height: 20),

          // Bagian 2: Tabel Pengeluaran Operasional
          pw.Text('2. Rincian Pengeluaran Operasional', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: navyDark)),
          pw.SizedBox(height: 8),
          expList.isEmpty
              ? pw.Text('Tidak ada pengeluaran operasional pada periode ini.', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600))
              : pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
            headerDecoration: pw.BoxDecoration(color: tealPrimary),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            border: pw.TableBorder.all(color: borderGrey, width: 0.5),
            headers: ['No', 'Keterangan Pengeluaran', 'Waktu', 'Nominal'],
            data: List.generate(expList.length, (i) {
              final e = expList[i];
              return [
                '${i + 1}',
                e['judul']?.toString() ?? '-',
                e['waktu']?.toString() ?? 'Hari Ini',
                formatRupiah(e['nominal'] as int),
              ];
            }),
          ),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfSummaryRow(String label, String value, {bool isBold = false, PdfColor? color}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: isBold ? 11 : 10,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: isBold ? 12 : 10,
            fontWeight: pw.FontWeight.bold,
            color: color ?? PdfColors.black,
          ),
        ),
      ],
    );
  }

  Future<void> _exportAndPrintPdf({
    required List<TransactionModel> validTrx,
    required List<ExpenseItem> expList,
    required int totalPendapatan,
    required int totalPengeluaran,
  }) async {
    setState(() => _isExporting = true);
    try {
      final pdfBytes = await _buildPdfBytes(
        validTrx: validTrx,
        expList: expList,
        totalPendapatan: totalPendapatan,
        totalPengeluaran: totalPengeluaran,
      );

      if (!mounted) return;
      final fileName = 'Laporan_MotoWash_${_selectedPeriode}_${_selectedDate.year}${_selectedDate.month.toString().padLeft(2, '0')}${_selectedDate.day.toString().padLeft(2, '0')}.pdf';

      await Printing.layoutPdf(
        name: fileName,
        onLayout: (_) async => pdfBytes,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat dokumen PDF: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _showPdfPreview({
    required List<TransactionModel> validTrx,
    required List<ExpenseItem> expList,
    required int totalPendapatan,
    required int totalPengeluaran,
  }) {
    final labaBersih = totalPendapatan - totalPengeluaran;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        height: MediaQuery.of(context).size.height * 0.78,
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 16),
            const Icon(Icons.water_drop_outlined, color: Color(0xFF14B8A6), size: 36),
            const Text('MotoWash POS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(
              'Laporan Keuangan $_selectedPeriode\n$_periodeDisplayLabel',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const Divider(height: 28),
            Expanded(
              child: ListView(
                children: [
                  _pdfRow('Total Transaksi Valid', '${validTrx.length} Transaksi'),
                  _pdfRow('Total Pendapatan Kotor', formatRupiah(totalPendapatan)),
                  _pdfRow('Total Pengeluaran Operasional', '- ${formatRupiah(totalPengeluaran)}'),
                  const Divider(height: 24),
                  _pdfRow('Laba Bersih (Net Profit)', formatRupiah(labaBersih), isBold: true),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isExporting
                    ? null
                    : () async {
                  Navigator.pop(sheetCtx);
                  await _exportAndPrintPdf(
                    validTrx: validTrx,
                    expList: expList,
                    totalPendapatan: totalPendapatan,
                    totalPengeluaran: totalPengeluaran,
                  );
                },
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: Text(_isExporting ? 'Menyiapkan PDF...' : 'Simpan / Cetak PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF14B8A6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pdfRow(String label, String val, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
          Text(
            val,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              fontSize: isBold ? 16 : 13,
              color: isBold ? const Color(0xFF0F766E) : const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final periodes = ['Harian', 'Mingguan', 'Bulanan'];

    return SafeArea(
      child: ValueListenableBuilder<List<TransactionModel>>(
        valueListenable: AppDataStore.transactions,
        builder: (context, trxList, _) {
          // Filter transaksi valid (tidak dibatalkan) DAN sesuai tanggal/periode aktif
          final validTrx = trxList.where((t) {
            if (t.status == 'Dibatalkan') return false;
            final tglTrx = _parseTanggal(t.waktu);
            return _isSesuaiPeriode(tglTrx);
          }).toList();

          final totalPendapatan = validTrx.fold<int>(0, (sum, item) => sum + item.harga);

          return ValueListenableBuilder<List<ExpenseItem>>(
            valueListenable: AppDataStore.expenses,
            builder: (context, expList, _) {
              // Filter pengeluaran sesuai tanggal/periode aktif
              final filteredExp = expList.where((e) {
                final tglExp = _parseTanggal(e['waktu']?.toString());
                return _isSesuaiPeriode(tglExp);
              }).toList();

              final totalPengeluaran = filteredExp.fold<int>(0, (sum, e) => sum + (e['nominal'] as int));
              final labaBersih = totalPendapatan - totalPengeluaran;

              return RefreshIndicator(
                color: const Color(0xFF14B8A6),
                onRefresh: AppDataStore.fetchTransactionsFromApi,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Laporan Keuangan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 14),
                      Row(
                        children: periodes.map((p) {
                          final active = _selectedPeriode == p;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: BouncyTap(
                                onTap: () => setState(() => _selectedPeriode = p),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(vertical: 11),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: active ? const Color(0xFF14B8A6) : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: active ? const Color(0xFF14B8A6) : const Color(0xFFE2E8F0)),
                                  ),
                                  child: Text(
                                    p,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: active ? Colors.white : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      BouncyTap(
                        onTap: _pickDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  _periodeDisplayLabel,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                                ),
                              ),
                              const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFF14B8A6)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Kartu Laba Bersih
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: const Color(0xFF0D2847), borderRadius: BorderRadius.circular(16)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Laba Bersih (Pendapatan - Pengeluaran)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${validTrx.length} Trx',
                                    style: const TextStyle(color: Color(0xFF2DD4BF), fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatRupiah(labaBersih),
                              style: TextStyle(
                                color: labaBersih < 0 ? Colors.redAccent : const Color(0xFF2DD4BF),
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Pemasukan: ${formatRupiah(totalPendapatan)}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                                Text('Pengeluaran: ${formatRupiah(totalPengeluaran)}', style: const TextStyle(color: Colors.redAccent, fontSize: 11)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Pengeluaran Operasional
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Pengeluaran Operasional', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                          TextButton.icon(
                            onPressed: _showTambahPengeluaranDialog,
                            icon: const Icon(Icons.add_circle_outline, size: 16, color: Color(0xFF0F766E)),
                            label: const Text('Catat Pengeluaran', style: TextStyle(fontSize: 12, color: Color(0xFF0F766E))),
                          ),
                        ],
                      ),
                      if (filteredExp.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                          child: const Text(
                            'Tidak ada pengeluaran operasional pada periode ini.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                          ),
                        )
                      else
                        ...filteredExp.map((e) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(e['judul'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                    Text(
                                      e['waktu']?.toString() ?? 'Hari Ini',
                                      style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '- ${formatRupiah(e['nominal'] as int)}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.redAccent),
                              ),
                            ],
                          ),
                        )),
                      const SizedBox(height: 20),

                      BouncyTap(
                        onTap: () => _showPdfPreview(
                          validTrx: validTrx,
                          expList: filteredExp,
                          totalPendapatan: totalPendapatan,
                          totalPengeluaran: totalPengeluaran,
                        ),
                        child: Container(
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: const Color(0xFF14B8A6), borderRadius: BorderRadius.circular(14)),
                          child: const Text('Unduh Laporan PDF', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}