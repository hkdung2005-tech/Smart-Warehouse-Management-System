import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:async';
import '../data/models/picking_item_model.dart';
import '../data/services/api_service.dart';

class PickingScannerScreen extends StatefulWidget {
  final int ginId; // ID của phiếu xuất
  final int staffId;

  const PickingScannerScreen({super.key, required this.ginId, required this.staffId});

  @override
  State<PickingScannerScreen> createState() => _PickingScannerScreenState();
}

class _PickingScannerScreenState extends State<PickingScannerScreen> {
  final ApiService _apiService = ApiService();
  
  String barcodeResult = "Bấm nút 'Danh sách lấy hàng' phía dưới\nđể chọn món hàng cần lấy trước.";
  bool isScanning = true;
  
  // Dữ liệu luồng Xuất
  List<PickingItem> pickingList = [];
  PickingItem? currentPickingTask; 

  // Các biến Offline & Khóa màn hình
  bool isOfflineDemo = false;
  List<Map<String, dynamic>> offlineQueue = [];
  Timer? _offlineTimer; 
  bool isSessionLocked = false; 
  TextEditingController pinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPickingList();
  }

  @override
  void dispose() {
    _offlineTimer?.cancel();
    pinController.dispose();
    super.dispose();
  }

  // ==========================================
  // TẢI DỮ LIỆU & TỰ ĐỘNG CHỐT PHIẾU
  // ==========================================
  Future<void> _loadPickingList() async {
    final data = await _apiService.getPickingList(widget.ginId);
    if (mounted) {
      setState(() { pickingList = data; });
      
      // 🔴 KIỂM TRA: Lấy đủ (Requested) HOẶC Lấy thiếu có báo cáo (SHORT_PICK) thì tính là XONG
      bool isAllDone = pickingList.isNotEmpty && pickingList.every((i) => i.pickedQty == i.requestedQty || i.status == "SHORT_PICK");
      if (isAllDone) {
         _showCompletionDialog();
      }
    }
  }

  void _showCompletionDialog() {
     showDialog(
       context: context, barrierDismissible: false,
       builder: (context) => AlertDialog(
          title: const Text('🎉 HOÀN TẤT!', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 22)),
          content: const Text('Bạn đã xử lý xong tất cả các món hàng trong phiếu.\nHệ thống sẽ tự động đóng và gửi báo cáo cho Quản lý.', style: TextStyle(fontSize: 16)),
          actions: [
             ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                onPressed: () {
                   Navigator.pop(context); // Đóng dialog
                   Navigator.pop(context); // Bắn văng người dùng ra lại màn hình Menu
                },
                child: const Text('Quay về Menu', style: TextStyle(color: Colors.white))
             )
          ]
       )
     );
  }

  // ==========================================
  // XỬ LÝ MẠNG & KHÓA MÀN HÌNH
  // ==========================================
  void _toggleNetwork() {
    setState(() {
      isOfflineDemo = !isOfflineDemo;
      if (isOfflineDemo) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('📶 Đã ngắt kết nối mạng! Chế độ Offline kích hoạt.'), backgroundColor: Colors.orange));
        _offlineTimer = Timer(const Duration(seconds: 60), () { 
          if (mounted) setState(() { isSessionLocked = true; }); 
        });
      } else {
        _offlineTimer?.cancel();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('📶 Đã có mạng! Đang đồng bộ...'), backgroundColor: Colors.green));
        _syncOfflineData();
      }
    });
  }

  Future<void> _syncOfflineData() async {
    if (offlineQueue.isEmpty) return;
    int successCount = 0; 
    int failCount = 0; 
    String lastError = "";

    for (var item in offlineQueue) {
      // 🔴 ĐÃ SỬA: Thêm widget.staffId vào hàm confirmPick
      String result = await _apiService.confirmPick(widget.ginId, widget.staffId, item['ginItemId'], item['location'], item['qty']);
      if (result == "OK" || result.contains("THÀNH CÔNG") || result.contains("HOÀN TẤT")) { 
        successCount++; 
      } else { 
        failCount++; 
        lastError = result; 
      }
    }

    setState(() {
      offlineQueue.clear();
      barcodeResult = failCount > 0 
          ? "⚠️ ĐỒNG BỘ CÓ LỖI!\nThất bại: $failCount | Lỗi: $lastError" 
          : "🎉 Đồng bộ thành công tất cả $successCount lệnh nhặt hàng!";
    });
    _loadPickingList(); // Gọi tải lại danh sách mới nhất
  }

  Widget _buildLockScreen() {
    return Scaffold(
      backgroundColor: Colors.blueGrey[900],
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_clock, size: 80, color: Colors.orange),
            const SizedBox(height: 20),
            const Text('PHIÊN LÀM VIỆC ĐÃ BỊ KHÓA', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text('Vui lòng nhập mã PIN (1234) để mở khóa.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 50),
              child: TextField(controller: pinController, obscureText: true, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(filled: true, fillColor: Colors.black26, hintText: 'Nhập mã PIN')),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: () {
                if (pinController.text == "1234") {
                  setState(() { isSessionLocked = false; pinController.clear(); });
                  if (isOfflineDemo) { 
                    _offlineTimer = Timer(const Duration(seconds: 60), () { if (mounted) setState(() { isSessionLocked = true; }); }); 
                  }
                }
              },
              child: const Text('Mở Khóa', style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  // ==========================================
  // XỬ LÝ QUÉT MÃ XUẤT KHO
  // ==========================================
  Future<void> _processBarcode(String scannedCode) async {
    setState(() { isScanning = false; barcodeResult = "Đang xử lý mã kệ: $scannedCode..."; });

    if (currentPickingTask == null) {
      setState(() { 
        barcodeResult = "⚠️ LỖI CHƯA CHỌN HÀNG!\nHãy bấm 'Danh sách lấy hàng' và chọn 1 món trước."; 
        isScanning = true; 
      });
      return;
    }

    if (scannedCode != currentPickingTask!.locationCode) {
       setState(() { 
         barcodeResult = "❌ SAI KỆ!\nHệ thống yêu cầu đến kệ [${currentPickingTask!.locationCode}]."; 
         isScanning = true; 
       });
       return;
    }

    int takeQty = currentPickingTask!.requestedQty - currentPickingTask!.pickedQty;
    _showConfirmQtyDialog(scannedCode, takeQty);
  }

  void _showConfirmQtyDialog(String locationCode, int maxQty) {
    TextEditingController qtyController = TextEditingController(text: maxQty.toString());
    
    showDialog(
      context: context, barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Xác nhận số lượng lấy'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Kệ: $locationCode', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
              const SizedBox(height: 10),
              TextField(
                controller: qtyController, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Số lượng thực tế lấy được', border: OutlineInputBorder()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () { Navigator.pop(context); setState(() { isScanning = true; barcodeResult = "Đã hủy thao tác."; }); }, child: const Text('Hủy', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () {
                int actualQty = int.tryParse(qtyController.text) ?? 0;
                if (actualQty <= 0 || actualQty > maxQty) {
                   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Số lượng phải lớn hơn 0 và không vượt quá $maxQty')));
                   return;
                }
                
                Navigator.pop(context);

                if (actualQty < maxQty) {
                   _showShortageReasonDialog(locationCode, actualQty, maxQty - actualQty);
                } else {
                   _submitPickToApi(locationCode, actualQty);
                }
              },
              child: const Text('Xác nhận', style: TextStyle(color: Colors.white)),
            )
          ]
        );
      }
    );
  }

  void _showShortageReasonDialog(String locationCode, int actualQty, int shortage) {
    TextEditingController reasonController = TextEditingController();
    showDialog(
      context: context, barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Báo cáo thiếu hàng', style: TextStyle(color: Colors.orange)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
             Text('Bạn đang lấy thiếu $shortage đơn vị so với yêu cầu.\nVui lòng nhập lý do báo cáo Quản lý:'),
             const SizedBox(height: 10),
             TextField(controller: reasonController, maxLines: 2, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'VD: Hàng hỏng, móp méo...')),
          ]
        ),
        actions: [
           TextButton(onPressed: () { Navigator.pop(context); setState(() { isScanning = true; barcodeResult = "Đã hủy thao tác."; }); }, child: const Text('Hủy', style: TextStyle(color: Colors.grey))),
           ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: () {
                 if (reasonController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Bắt buộc phải nhập lý do!')));
                    return;
                 }
                 Navigator.pop(context);
                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Đã ghi nhận lý do vào hệ thống!'), backgroundColor: Colors.orange));
                 
                 // GỬI KÈM LÝ DO QUA API
                 _submitPickToApi(locationCode, actualQty, reason: reasonController.text); 
              },
              child: const Text('Gửi báo cáo', style: TextStyle(color: Colors.white))
           )
        ]
      )
    );
  }

  Future<void> _submitPickToApi(String locationCode, int qtyToPick, {String reason = ""}) async {
    if (isOfflineDemo) {
      setState(() {
        offlineQueue.add({'ginItemId': currentPickingTask!.ginItemId, 'qty': qtyToPick, 'location': locationCode});
        barcodeResult = "⚠️ ĐÃ LƯU OFFLINE!\nLấy $qtyToPick hàng từ kệ $locationCode.";
        currentPickingTask = null; isScanning = true;
      });
      return;
    }

    // Gửi API
    String result = await _apiService.confirmPick(widget.ginId, widget.staffId, currentPickingTask!.ginItemId, locationCode, qtyToPick, reason: reason);

    // 🔴 ĐÃ SỬA: Bắt thêm từ khóa "ghi nhận" để khớp với thông báo bù hàng từ C#
    if (result == "OK" || result.contains("THÀNH CÔNG") || result.contains("HOÀN TẤT") || result.contains("ghi nhận")) {
      setState(() { 
        
        // 🔴 Ưu tiên hiển thị thông báo xịn xò (như bù hàng tự động) từ C# gửi về nếu có
        if (result.contains("⚠️") || result.contains("🎉") || result.contains("✅")) {
             // Giả định result đang chứa message Json đã parse, hoặc raw string C#
             // (Xóa dấu ngoặc nhọn nếu parse json lỗi)
             barcodeResult = result.replaceAll('{"message":"', '').replaceAll('","isCompleted":false}', '').replaceAll('","isCompleted":true}', '');
        } else {
             barcodeResult = "🎉 LẤY HÀNG THÀNH CÔNG!\nKệ: $locationCode - Số lượng: $qtyToPick"; 
        }

        currentPickingTask = null; 
        isScanning = true; 
      });
      
      // 🔴 QUAN TRỌNG: Gọi lại hàm này để load danh sách lấy hàng mới nhất (Bao gồm nhiệm vụ bù hàng C# vừa đẻ ra)
      _loadPickingList(); 
    } else {
      setState(() { barcodeResult = "❌ Lỗi: $result"; isScanning = true; });
    }
  }

  void _showManualEntryDialog() {
    TextEditingController manualCodeController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nhập mã thủ công'),
          content: TextField(
            controller: manualCodeController, 
            decoration: const InputDecoration(
              hintText: 'Nhập mã Kệ (VD: LOC-A1)', 
              border: OutlineInputBorder()
            ), 
            autofocus: true
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() => isScanning = true);
              }, 
              child: const Text('Hủy')
            ),
            ElevatedButton(
              onPressed: () { 
                String code = manualCodeController.text.trim(); 
                Navigator.pop(context); 
                if (code.isNotEmpty) _processBarcode(code); 
              }, 
              child: const Text('Xác nhận')
            ),
          ],
        );
      },
    );
  }

  // ==========================================
  // HIỂN THỊ DANH SÁCH NHẶT HÀNG
  // ==========================================
  void _showTaskListSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📜 Danh sách cần ĐI NHẶT (FEFO)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.redAccent)),
              const Divider(height: 30),
              
              if (pickingList.isEmpty) const Text('Đang tải hoặc phiếu đã hoàn tất...')
              else Expanded(
                child: ListView.builder(
                  itemCount: pickingList.length,
                  itemBuilder: (context, index) {
                    final item = pickingList[index];
                    // KIỂM TRA TICK XANH CHO CẢ TRƯỜNG HỢP SHORT_PICK (Lấy thiếu báo cáo)
                    bool isDone = item.pickedQty == item.requestedQty || item.status == "SHORT_PICK";
                    
                    return Card(
                      color: isDone ? Colors.green.shade50 : Colors.white,
                      child: ListTile(
                        leading: const Icon(Icons.outbox, color: Colors.redAccent),
                        title: Text(item.productName, style: TextStyle(fontWeight: FontWeight.bold, decoration: isDone ? TextDecoration.lineThrough : null)),
                        subtitle: Text('Đến kệ: ${item.locationCode} (Lô: ${item.lotNumber})\nĐã lấy: ${item.pickedQty}/${item.requestedQty}', style: const TextStyle(color: Colors.blueGrey)),
                        trailing: isDone 
                          ? const Icon(Icons.check_circle, color: Colors.green, size: 30) 
                          : ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                            onPressed: () { 
                              setState(() { 
                                currentPickingTask = item; 
                                barcodeResult = "👉 Hãy đến kệ [${item.locationCode}]\nQuét mã kệ để xác nhận lấy hàng!"; 
                                isScanning = true; 
                              });
                              Navigator.pop(context);
                            },
                            child: const Text("Chọn", style: TextStyle(color: Colors.white))
                          ),
                      ),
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

  @override
  Widget build(BuildContext context) {
    if (isSessionLocked) return _buildLockScreen();

    return Scaffold(
      appBar: AppBar(
        title: Text('XUẤT KHO: ${widget.ginId} ${offlineQueue.isNotEmpty ? "(${offlineQueue.length} Offline)" : ""}'), 
        backgroundColor: isOfflineDemo ? Colors.orange : Colors.redAccent, 
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: Icon(isOfflineDemo ? Icons.wifi_off : Icons.wifi), onPressed: _toggleNetwork),
          IconButton(
            icon: Icon(isScanning ? Icons.videocam : Icons.videocam_off), 
            tooltip: isScanning ? 'Tạm dừng Camera' : 'Bật lại Camera',
            onPressed: () {
              setState(() {
                isScanning = !isScanning;
                if (!isScanning) {
                  barcodeResult = "Đã tạm dừng Camera để tiết kiệm pin.";
                } else {
                  barcodeResult = "Camera đã bật. Sẵn sàng quét mã.";
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.keyboard), 
            onPressed: () { 
              setState(() { isScanning = false; }); 
              _showManualEntryDialog(); 
            }
          )
        ],
      ),
      body: Column(
        children: [
          if (isOfflineDemo) Container(width: double.infinity, color: Colors.orangeAccent, padding: const EdgeInsets.all(5), child: const Text("⚠️ Đang ở chế độ Offline (Mất mạng)", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(
            flex: 2,
            child: isScanning 
                ? MobileScanner(onDetect: (capture) { for (final barcode in capture.barcodes) { if (barcode.rawValue != null && isScanning) { _processBarcode(barcode.rawValue!); break; } } })
                : Container(color: Colors.black, child: const Center(child: Text('Đã tạm dừng Camera', style: TextStyle(color: Colors.white)))),
          ),
          Expanded(
            flex: 1,
            child: Container(
              width: double.infinity, color: Colors.white, padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Text(barcodeResult, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87), textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    if (currentPickingTask != null)
                      ElevatedButton.icon(
                        onPressed: () => setState(() { isScanning = true; currentPickingTask = null; barcodeResult = "Đã hủy thao tác. Hãy chọn lại."; }), 
                        icon: const Icon(Icons.cancel), 
                        label: const Text('Hủy thao tác hiện tại')
                      )
                  ],
                ),
              ),
            ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showTaskListSheet, 
        icon: const Icon(Icons.format_list_bulleted), 
        label: const Text('Danh sách lấy hàng'), 
        backgroundColor: Colors.redAccent, 
        foregroundColor: Colors.white
      ),
    );
  }
}