import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../data/services/api_service.dart';

class SccScannerScreen extends StatefulWidget {
  final int sccId; 
  final int staffId; 

  const SccScannerScreen({super.key, required this.sccId, required this.staffId});

  @override
  State<SccScannerScreen> createState() => _SccScannerScreenState();
}

class _SccScannerScreenState extends State<SccScannerScreen> {
  final ApiService _apiService = ApiService();
  bool isScanning = true;
  String barcodeResult = "Đưa camera vào mã vạch KỆ cần kiểm kê.";
  
  List<dynamic> countList = [];

  @override
  void initState() {
    super.initState();
    _loadCountList();
  }

  Future<void> _loadCountList() async {
    final data = await _apiService.getBlindCountList(widget.sccId);
    if (mounted) setState(() { countList = data; });
  }

  Future<void> _processBarcode(String scannedCode) async {
    setState(() { isScanning = false; barcodeResult = "Đang kiểm tra kệ: $scannedCode..."; });

    try {
      // 🔴 TÌM TẤT CẢ CÁC LÔ HÀNG THUỘC KỆ VỪA QUÉT
      var itemsInLocation = countList.where((item) => item['locationCode'] == scannedCode).toList();

      if (itemsInLocation.isEmpty) {
        setState(() { barcodeResult = "❌ SAI KỆ! Kệ này không nằm trong phiếu kiểm kê."; isScanning = true; });
        return;
      }

      // 🔴 BẬT BOTTOM SHEET DANH SÁCH LÔ HÀNG ĐỂ ĐẾM (THAY VÌ LẤY .FIRST NHƯ CŨ)
      _showLocationItemsSheet(scannedCode, itemsInLocation);

    } catch (e) {
      setState(() { barcodeResult = "❌ Lỗi hệ thống: $e"; isScanning = true; });
    }
  }

  // ========================================================
  // 🔴 BOTTOM SHEET: DANH SÁCH CÁC LÔ TRÊN KỆ VỪA QUÉT
  // ========================================================
  void _showLocationItemsSheet(String locationCode, List<dynamic> itemsInLocation) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      isDismissible: false, 
      enableDrag: false,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return Container(
              padding: const EdgeInsets.all(20),
              height: MediaQuery.of(context).size.height * 0.7, 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Text("📜 Các lô hàng trên Kệ $locationCode", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.purple[700]))),
                  const Divider(),
                  const Text("Bấm vào từng dòng bên dưới để nhập số lượng:", style: TextStyle(fontStyle: FontStyle.italic)),
                  const SizedBox(height: 10),
                  
                  // DANH SÁCH LÔ HÀNG TRÊN KỆ NÀY
                  Expanded(
                    child: ListView.builder(
                      itemCount: itemsInLocation.length,
                      itemBuilder: (context, index) {
                        var item = itemsInLocation[index];
                        bool isCounted = item['status'] == 'COUNTED';

                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: Icon(isCounted ? Icons.inventory_2 : Icons.inventory_2_outlined, color: isCounted ? Colors.green : Colors.grey),
                            title: Text(item['productName'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text("Lô: ${item['lotNumber']}\nĐã đếm: ${isCounted ? item['countedQty'] : '?'}"),
                            trailing: Text(
                              isCounted ? "Đã đếm" : "Chờ đếm", 
                              style: TextStyle(color: isCounted ? Colors.green : Colors.orange, fontWeight: FontWeight.bold)
                            ),
                            onTap: () {
                              // BẤM VÀO ĐỂ NHẬP SỐ LƯỢNG
                              _showBlindCountDialog(item, setSheetState);
                            },
                          ),
                        );
                      }
                    ),
                  ),

                  // NÚT HOÀN TẤT KỆ
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      onPressed: () {
                        Navigator.pop(context); 
                        setState(() { 
                          isScanning = true; 
                          barcodeResult = "✅ Đã xong $locationCode. Mời quét kệ tiếp theo.";
                        });
                      },
                      child: const Text('Hoàn tất kệ này', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            );
          }
        );
      }
    );
  }

  // ========================================================
  // 🔴 DIALOG NHẬP SỐ LƯỢNG (CẬP NHẬT GIAO DIỆN)
  // ========================================================
  void _showBlindCountDialog(dynamic task, StateSetter setSheetState) {
    TextEditingController qtyController = TextEditingController();
    bool hasCountedBefore = task['status'] == 'COUNTED';
    if (hasCountedBefore) qtyController.text = task['countedQty'].toString();

    showDialog(
      context: context, barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('🕵️ ĐẾM MÙ (Blind Count)', style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Kệ: ${task['locationCode']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text('Sản phẩm: ${task['productName']}'),
              Text('Lô: ${task['lotNumber']}'),
              const SizedBox(height: 15),
              const Text('Hệ thống đang ẩn số lượng.', style: TextStyle(color: Colors.redAccent, fontStyle: FontStyle.italic)),
              const Text('Vui lòng đếm thực tế và nhập vào bên dưới:'),
              const SizedBox(height: 10),
              TextField(
                controller: qtyController, keyboardType: TextInputType.number, autofocus: true, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.purple),
                decoration: InputDecoration(labelText: 'Số lượng đếm được', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
              ),
              if (hasCountedBefore)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text('⚠️ Chú ý: Bạn đang sửa lại số liệu của lô ĐÃ ĐẾM!', style: TextStyle(color: Colors.orange, fontSize: 12), textAlign: TextAlign.center),
                )
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            TextButton(onPressed: () { Navigator.pop(context); }, child: const Text('Hủy', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
              onPressed: () async {
                int actualQty = int.tryParse(qtyController.text) ?? -1;
                if (actualQty < 0) {
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Vui lòng nhập số hợp lệ!')));
                   return;
                }
                Navigator.pop(context); // Đóng popup nhập số

                String result = await _apiService.submitCount(task['sccItemId'], actualQty, widget.staffId);
                
                if (result == "OK" || result.contains("thực tế") || result.contains("ghi nhận")) {
                   // Cập nhật lại UI trong Bottom Sheet
                   setSheetState(() {
                     task['status'] = 'COUNTED';
                     task['countedQty'] = actualQty;
                   });
                   // Cập nhật lại list gốc bên ngoài
                   int index = countList.indexWhere((e) => e['sccItemId'] == task['sccItemId']);
                   if (index != -1) {
                     setState(() {
                       countList[index]['status'] = 'COUNTED';
                       countList[index]['countedQty'] = actualQty;
                     });
                   }
                   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ Đã ghi nhận đếm: $actualQty cái ở lô ${task['lotNumber']}'), backgroundColor: Colors.green, duration: const Duration(seconds: 1)));
                } else {
                   setState(() { barcodeResult = "❌ Lỗi: $result"; isScanning = true; });
                }
              },
              child: const Text('Gửi số liệu', style: TextStyle(color: Colors.white)),
            )
          ]
        );
      }
    );
  }

  void _showManualEntryDialog() {
    TextEditingController manualCodeController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nhập mã Kệ thủ công'),
        content: TextField(controller: manualCodeController, autofocus: true, decoration: const InputDecoration(hintText: 'VD: LOC-A1', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () { Navigator.pop(context); setState(() => isScanning = true); }, child: const Text('Hủy')),
          ElevatedButton(onPressed: () { String code = manualCodeController.text.trim(); Navigator.pop(context); if (code.isNotEmpty) _processBarcode(code); }, child: const Text('Xác nhận')),
        ],
      ),
    );
  }

  void _showTaskListSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📜 Danh sách Kệ cần đếm', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.purple)),
              const Divider(height: 30),
              if (countList.isEmpty) const Text('Đang tải...')
              else Expanded(
                child: ListView.builder(
                  itemCount: countList.length,
                  itemBuilder: (context, index) {
                    final item = countList[index];
                    bool isDone = item['status'] == 'COUNTED';
                    return ListTile(
                      leading: Icon(Icons.inventory, color: isDone ? Colors.green : Colors.grey),
                      title: Text(item['locationCode'], style: TextStyle(fontWeight: FontWeight.bold, decoration: isDone ? TextDecoration.lineThrough : null)),
                      subtitle: Text('${item['productName']} (Lô: ${item['lotNumber']})'),
                      trailing: isDone ? const Text('Đã đếm', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)) : const Text('Chờ đếm', style: TextStyle(color: Colors.orange)),
                    );
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }

  // ========================================================
  // 🔴 HÀM MỚI: NỘP BÀI CHO QUẢN LÝ 
  // ========================================================
  void _submitToManager() async {
    bool hasPending = countList.any((item) => item['status'] == 'PENDING');
    if (hasPending) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Bạn phải đếm xong toàn bộ danh sách mới được nộp!'), backgroundColor: Colors.red));
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xác nhận nộp bài", style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold)),
        content: const Text("Bạn có chắc chắn đã đếm xong toàn bộ kho theo yêu cầu? Hành động này sẽ gửi kết quả cho Quản lý chốt sổ."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Kiểm tra lại")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
            onPressed: () async {
              Navigator.pop(ctx);
              
              // 🔴 GỌI API NỘP BÀI MÀ BẠN ĐÃ THÊM Ở TIN NHẮN TRƯỚC
              String result = await _apiService.submitSccToManager(widget.sccId, widget.staffId);
              if (result == "OK" || result.contains("✅") || result.contains("thành công")) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("🎉 Đã nộp kết quả thành công!"), backgroundColor: Colors.green));
                Navigator.pop(context); // Văng ra ngoài danh sách phiếu
              } else {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result), backgroundColor: Colors.red));
              }
            },
            child: const Text("Nộp Kết Quả", style: TextStyle(color: Colors.white)),
          )
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    // 🔴 THANH TIẾN ĐỘ ĐẾM MÙ
    int totalItems = countList.length;
    int countedItems = countList.where((item) => item['status'] == 'COUNTED').length;
    double progress = totalItems == 0 ? 0 : countedItems / totalItems;

    return Scaffold(
      appBar: AppBar(
        title: Text('KIỂM KÊ (SCC: ${widget.sccId})'), 
        backgroundColor: Colors.purple, foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(isScanning ? Icons.videocam : Icons.videocam_off), 
            onPressed: () => setState(() => isScanning = !isScanning),
          ),
          IconButton(icon: const Icon(Icons.keyboard), onPressed: () { setState(() => isScanning = false); _showManualEntryDialog(); })
        ],
      ),
      body: Column(
        children: [
          Expanded(flex: 3, child: isScanning 
              ? MobileScanner(onDetect: (capture) { for (final barcode in capture.barcodes) { if (barcode.rawValue != null && isScanning) { _processBarcode(barcode.rawValue!); break; } } })
              : Container(color: Colors.black, child: const Center(child: Text('Đã tắt Camera', style: TextStyle(color: Colors.white))))),
          
          Expanded(flex: 2, child: Container(
            width: double.infinity, color: Colors.white, padding: const EdgeInsets.all(20),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("Tiến độ: $countedItems / $totalItems lô hàng", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(value: progress, minHeight: 10, color: Colors.purple, backgroundColor: Colors.purple[100]),
                  const SizedBox(height: 20),
                  Text(barcodeResult, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.purple), textAlign: TextAlign.center),
                ],
            ),
          ))
        ],
      ),

      // 🔴 NÚT NỘP BÀI (Chỉ hiện khi đếm đủ 100%)
      floatingActionButton: totalItems > 0 && countedItems == totalItems
        ? FloatingActionButton.extended(
            onPressed: _submitToManager,
            backgroundColor: Colors.green,
            icon: const Icon(Icons.send, color: Colors.white),
            label: const Text('NỘP KẾT QUẢ KIỂM KÊ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          )
        : FloatingActionButton.extended(
            onPressed: _showTaskListSheet, icon: const Icon(Icons.list), label: const Text('Tiến độ đếm'), backgroundColor: Colors.purple, foregroundColor: Colors.white
          ),
    );
  }
}