import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:async'; 
import '../controllers/scanner_controller.dart';
import '../data/models/product_model.dart';
import '../data/services/api_service.dart';


class ScannerScreen extends StatefulWidget {
  final int grnId;
  final int staffId;

  const ScannerScreen({super.key, required this.grnId, required this.staffId});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final ScannerController _controller = ScannerController();
  final ApiService _apiService = ApiService();
  
  String barcodeResult = "Đưa camera vào mã vạch\nHoặc bấm nút góc trên bên phải để nhập tay";
  bool isScanning = true;
  
  bool isWaitingForLocation = false;
  ProductModel? pendingProduct;
  int pendingQty = 0;
  String pendingLot = "";
  String pendingExpiry = "";
  String pendingReason = ""; // 🔴 BIẾN MỚI: LƯU LÝ DO DƯ/THIẾU HÀNG
  
  List<dynamic> expectedItems = [];
  Map<int, int> initialQuantities = {};
  Map<int, String> lockedLotForSplit = {}; 
  Map<int, String> lockedExpiryForSplit = {}; 

  bool isOfflineDemo = false; 
  List<Map<String, dynamic>> offlineQueue = []; 
  Timer? _offlineTimer; 
  bool isSessionLocked = false; 
  TextEditingController pinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadExpectedItems();
  }

  @override
  void dispose() {
    _offlineTimer?.cancel();
    pinController.dispose();
    super.dispose();
  }

  void _toggleNetwork() {
    setState(() {
      isOfflineDemo = !isOfflineDemo;
      if (isOfflineDemo) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('📶 Đã ngắt kết nối mạng! Chuyển sang Offline.'), backgroundColor: Colors.orange));
        _offlineTimer = Timer(const Duration(seconds: 60), () { 
          if (mounted) setState(() { isSessionLocked = true; });
        });
      } else {
        _offlineTimer?.cancel();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('📶 Đã có mạng! Đang đồng bộ dữ liệu...'), backgroundColor: Colors.green));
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
      String result = await _apiService.confirmPutAway(
        widget.grnId, widget.staffId, item['location'], item['lot'], item['expiry'], item['productId'], item['qty'], item['reason'] ?? ""
      );
      
      if (result == "OK" || result.contains("✅")) {
        successCount++;
      } else {
        failCount++;
        lastError = result; 
      }
    }

    setState(() {
      offlineQueue.clear();
      if (failCount > 0) {
        barcodeResult = "⚠️ ĐỒNG BỘ CÓ LỖI!\nThành công: $successCount | Thất bại: $failCount\nChi tiết lỗi: $lastError";
      } else {
        barcodeResult = "🎉 Đồng bộ thành công tất cả $successCount mã lên Server!";
      }
    });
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
            const Text('Mất kết nối mạng quá thời gian quy định.\nVui lòng nhập mã PIN cá nhân (1234) để mở khóa.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 50),
              child: TextField(
                controller: pinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(filled: true, fillColor: Colors.black26, hintText: 'Nhập mã PIN', hintStyle: TextStyle(color: Colors.white54)),
              ),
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
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Mã PIN không chính xác!'), backgroundColor: Colors.red));
                }
              },
              child: const Text('Mở Khóa Phiên', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _loadExpectedItems() async {
    final data = await _apiService.getGrnDetails(widget.grnId);
    if (data != null && data['grnDetails'] != null) {
      setState(() { 
        expectedItems = data['grnDetails']; 
        if (initialQuantities.isEmpty) {
          for (var item in expectedItems) {
            initialQuantities[item['productId']] = item['expectedQuantity'];
          }
        }
      });
    }
  }

  Future<void> _processBarcode(String scannedCode) async {
    setState(() {
      isScanning = false;
      barcodeResult = "Đang xử lý mã: $scannedCode...";
    });

    if (isWaitingForLocation) {
      if (scannedCode.startsWith('LOC-')) {
        
        if (isOfflineDemo) {
          setState(() {
            offlineQueue.add({
              'productId': pendingProduct!.productId, 'qty': pendingQty, 'lot': pendingLot, 'expiry': pendingExpiry, 'location': scannedCode, 'reason': pendingReason
            });
            barcodeResult = "⚠️ LƯU TẠM OFFLINE!\nĐã cất hàng vào kệ $scannedCode.\n(Sẽ đồng bộ lên hệ thống khi có mạng)";
            isWaitingForLocation = false; pendingProduct = null; pendingReason = ""; isScanning = true;
          });
          return; 
        }

        // 🔴 ĐÃ TRUYỀN BIẾN LÝ DO VÀO API
        String result = await _apiService.confirmPutAway(
          widget.grnId, widget.staffId, scannedCode, pendingLot, pendingExpiry, pendingProduct!.productId, pendingQty, pendingReason
        );

        if (result == "OK" || result.contains("✅")) {
          await _loadExpectedItems();
          
          var updatedItem = expectedItems.firstWhere((e) => e['productId'] == pendingProduct!.productId, orElse: () => null);
          int remaining = updatedItem != null ? updatedItem['expectedQuantity'] : 0;

          setState(() { 
            if (remaining > 0) {
               barcodeResult = "$result\n\n📦 CÒN DƯ: $remaining cái chưa cất.\n👉 Hãy quét lại mã Sản phẩm này để cất phần dư.";
            } else {
               barcodeResult = "🎉 THÀNH CÔNG!\nĐã cất xong toàn bộ mặt hàng này vào kho.";
            }
            isWaitingForLocation = false; pendingProduct = null; pendingReason = "";
          });
          
          Future.delayed(const Duration(seconds: 3), () { if (mounted) setState(() => isScanning = true); });
        } else {
          setState(() { barcodeResult = "❌ Cất hàng thất bại!"; isWaitingForLocation = false; pendingProduct = null; pendingReason = ""; });
          if (mounted) {
            showDialog(
              context: context, barrierDismissible: false,
              builder: (context) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  title: const Row(children: [Icon(Icons.error_outline, color: Colors.red, size: 28), SizedBox(width: 10), Text('TỪ CHỐI CẤT HÀNG', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))]),
                  content: Text(result, style: const TextStyle(fontSize: 16)),
                  actions: [TextButton(onPressed: () { Navigator.of(context).pop(); setState(() => isScanning = true); }, child: const Text('Đã hiểu, Quét lại'))],
              ),
            );
          }
        }
      } else {
        setState(() { barcodeResult = "⚠️ Sai quy trình!\nBạn phải nhập mã KỆ HÀNG (Bắt đầu bằng LOC-)."; isScanning = true; });
      }
    } 
    else {
      ProductModel? product = await _apiService.getProductByBarcode(scannedCode);
      if (product != null) {
        List<int> expectedIds = expectedItems.map<int>((item) => item['productId'] as int).toList();
        if (!expectedIds.contains(product.productId)) {
          setState(() { barcodeResult = "❌ LỖI: Sản phẩm '${product.productName}' không nằm trong phiếu này!\nVui lòng kiểm tra lại."; isScanning = true; });
          return; 
        }
        _showPutAwayDialog(product);
      } else {
        setState(() {
          barcodeResult = "❌ TỪ CHỐI NHẬN HÀNG:\nMã vạch '$scannedCode' chưa được khai báo trong hệ thống hoặc không hợp lệ!";
          isScanning = true;
        });
      }
    }
  }

  void _showManualEntryDialog() {
    TextEditingController manualCodeController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nhập mã thủ công'),
          content: TextField(controller: manualCodeController, decoration: const InputDecoration(hintText: 'Nhập mã vạch hoặc mã kệ (LOC-...)', border: OutlineInputBorder()), autofocus: true),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
            ElevatedButton(onPressed: () { String code = manualCodeController.text.trim(); Navigator.pop(context); if (code.isNotEmpty) _processBarcode(code); }, child: const Text('Xác nhận')),
          ],
        );
      },
    );
  }

  void _showPutAwayDialog(ProductModel product) {
    TextEditingController qtyController = TextEditingController();
    
    bool isLocked = lockedLotForSplit.containsKey(product.productId);
    TextEditingController lotController = TextEditingController(text: isLocked ? lockedLotForSplit[product.productId] : "");
    TextEditingController dateController = TextEditingController(text: isLocked ? lockedExpiryForSplit[product.productId] : "2026-12-31");

    showDialog(
      context: context, barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text('Nhập kho: ${product.productName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: qtyController, decoration: const InputDecoration(labelText: 'Số lượng thực tế'), keyboardType: TextInputType.number, autofocus: true),
              
              TextField(
                controller: lotController, 
                decoration: InputDecoration(
                  labelText: isLocked ? 'Mã Lô (Đã khóa do chia kệ)' : 'Mã Lô (Bắt buộc)',
                  filled: isLocked, fillColor: isLocked ? Colors.grey[200] : null
                ), 
                readOnly: isLocked 
              ),
              
              TextField(
                controller: dateController, 
                decoration: InputDecoration(
                  labelText: 'Hạn sử dụng (YYYY-MM-DD)',
                  filled: isLocked, fillColor: isLocked ? Colors.grey[200] : null
                ), 
                readOnly: isLocked 
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () { Navigator.pop(context); setState(() { isScanning = true; barcodeResult = "Đã hủy nhập kho."; }); }, child: const Text('Hủy', style: TextStyle(color: Colors.red))),
            ElevatedButton(
              onPressed: () {
                if (lotController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ LỖI: Bắt buộc phải nhập Mã Lô (Lot Number)!'), backgroundColor: Colors.red));
                  return;
                }

                DateTime? parsedDate = DateTime.tryParse(dateController.text);
                if (parsedDate == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Định dạng ngày không hợp lệ!'), backgroundColor: Colors.red)); return; }

                DateTime today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
                DateTime expiry = DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
                int minDays = 0; try { minDays = (product as dynamic).minShelfLifeDays ?? 0; } catch(e) {}
                DateTime minAllowedDate = today.add(Duration(days: minDays));

                if (expiry.isBefore(minAllowedDate) || expiry.compareTo(today) <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(minDays > 0 && expiry.isAfter(today) ? '❌ LỖI: Hàng cận Date! Yêu cầu HSD tối thiểu phải còn $minDays ngày.' : '❌ LỖI: Lô hàng này đã HẾT HẠN!'), backgroundColor: Colors.red, duration: const Duration(seconds: 4))); return; 
                }

                int expectedQty = 0;
                for (var item in expectedItems) {
                    if (item['productId'] == product.productId) {
                        expectedQty = item['expectedQuantity'] ?? 0; break;
                    }
                }
                
                int actualQty = int.tryParse(qtyController.text.trim()) ?? 0;
                if (actualQty <= 0) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Số lượng phải lớn hơn 0'))); return; }

                // ========================================================
                // 🔴 XỬ LÝ DƯ HÀNG: MỞ DIALOG ĐIỀN LÝ DO
                // ========================================================
                if (actualQty > expectedQty) {
                  Navigator.pop(context); 
                  _showSurplusReasonDialog(product, actualQty, expectedQty, lotController.text.trim(), dateController.text);
                  return; 
                }

                // ========================================================
                // 🔴 XỬ LÝ THIẾU HÀNG: MỞ DIALOG ĐIỀN LÝ DO HOẶC CHIA KỆ
                // ========================================================
                int shortage = expectedQty - actualQty;
                if (shortage > 0) {
                  Navigator.pop(context); 
                  _showSplitOrShortageDialog(product, actualQty, expectedQty, lotController.text.trim(), dateController.text);
                  return; 
                }

                lockedLotForSplit.remove(product.productId); 
                lockedExpiryForSplit.remove(product.productId);

                setState(() {
                  pendingProduct = product; pendingQty = actualQty; pendingLot = lotController.text.trim(); pendingExpiry = dateController.text; pendingReason = "";
                  isWaitingForLocation = true; isScanning = true;
                  barcodeResult = "🛒 Đã ghi nhận Lô: $pendingLot.\n👉 BƯỚC TIẾP THEO: Hãy quét mã KỆ HÀNG để cất vào!";
                });
                Navigator.pop(context);
              },
              child: const Text('Tiếp tục'),
            ),
          ],
        );
      },
    );
  }

  // 🔴 MỚI: BẢNG HỎI LÝ DO KHI NHẬP DƯ HÀNG
  void _showSurplusReasonDialog(ProductModel product, int actualQty, int expectedQty, String lot, String expiry) {
    TextEditingController reasonController = TextEditingController();
    int surplus = actualQty - expectedQty;
    
    showDialog(
      context: context, barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Row(children: [Icon(Icons.warning_amber_rounded, color: Colors.orange), SizedBox(width: 8), Text('Phát hiện Dư Hàng!', style: TextStyle(color: Colors.orange))]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Yêu cầu cất $expectedQty cái, nhưng bạn nhập $actualQty cái (DƯ $surplus CÁI).\n\n⚠️ Bạn chỉ được phép cất $expectedQty cái lên kệ.\nVui lòng nhập lý do dư hàng (VD: Nhà cung cấp giao dư) để báo cáo Quản lý lập phiếu trả:', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              TextField(controller: reasonController, maxLines: 3, decoration: const InputDecoration(hintText: 'Nhập lý do dư hàng...', border: OutlineInputBorder()), autofocus: true),
            ],
          ),
          actions: [
            TextButton(onPressed: () { Navigator.pop(context); setState(() { isScanning = true; barcodeResult = "Đã hủy cất hàng do chưa nhập lý do dư."; }); }, child: const Text('Hủy bỏ', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: () {
                if (reasonController.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Bắt buộc phải nhập lý do dư hàng!'), backgroundColor: Colors.red)); return; }
                
                setState(() {
                  pendingProduct = product; pendingQty = actualQty; pendingLot = lot; pendingExpiry = expiry; pendingReason = reasonController.text.trim();
                  isWaitingForLocation = true; isScanning = true;
                  barcodeResult = "🛒 Lô: $lot. Sẽ cất $expectedQty cái (Báo cáo dư $surplus).\n👉 BƯỚC TIẾP THEO: Hãy quét mã KỆ HÀNG để cất vào!";
                });
                Navigator.pop(context);
              },
              child: const Text('Ghi nhận & Đi tiếp', style: TextStyle(color: Colors.white)),
            )
          ],
        );
      }
    );
  }

  void _showSplitOrShortageDialog(ProductModel product, int actualQty, int expectedQty, String lot, String expiry) {
    int remaining = expectedQty - actualQty;
    showDialog(
      context: context, barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('📦 CHIA KỆ HAY THIẾU HÀNG?', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
          content: Text('Phiếu yêu cầu cất $expectedQty cái, nhưng bạn chỉ nhập $actualQty cái.\nVui lòng chọn lý do bên dưới:'),
          actions: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                  icon: const Icon(Icons.call_split, color: Colors.white),
                  label: const Text('Kệ đầy, tôi chia phần dư sang kệ khác', style: TextStyle(color: Colors.white)),
                  onPressed: () {
                    Navigator.pop(context);
                    lockedLotForSplit[product.productId] = lot;
                    lockedExpiryForSplit[product.productId] = expiry;
                    setState(() {
                      pendingProduct = product; pendingQty = actualQty; pendingLot = lot; pendingExpiry = expiry; pendingReason = ""; // Không cần lý do vì chia kệ
                      isWaitingForLocation = true; isScanning = true;
                      barcodeResult = "📦 CHIA NHỎ HÀNG: Sẽ cất trước $actualQty cái.\n(Phần dư $remaining cái sẽ quét cất sau)\n\n👉 BƯỚC TIẾP: Quét mã KỆ HÀNG để cất!";
                    });
                  }
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                  icon: const Icon(Icons.warning, color: Colors.white),
                  label: const Text('Nhà cung cấp giao thiếu hàng', style: TextStyle(color: Colors.white)),
                  onPressed: () {
                    Navigator.pop(context);
                    lockedLotForSplit.remove(product.productId); 
                    lockedExpiryForSplit.remove(product.productId);
                    _showReasonDialog(product, actualQty, lot, expiry, remaining);
                  }
                ),
                const SizedBox(height: 10),
                TextButton(onPressed: () { Navigator.pop(context); setState(() => isScanning = true); }, child: const Text('Hủy bỏ', style: TextStyle(color: Colors.grey)))
              ],
            )
          ]
        );
      }
    );
  }

  // 🔴 ĐÃ GỠ BỎ CHỮ ">5%"
  void _showReasonDialog(ProductModel product, int actualQty, String lot, String expiry, int shortage) {
    TextEditingController reasonController = TextEditingController();
    showDialog(
      context: context, barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Row(children: [Icon(Icons.warning, color: Colors.red), SizedBox(width: 8), Text('Yêu cầu Lý do', style: TextStyle(color: Colors.red))]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Phát hiện nhận thiếu $shortage cái.\nVui lòng cung cấp lý do để báo cáo Quản lý:', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              TextField(controller: reasonController, maxLines: 3, decoration: const InputDecoration(hintText: 'Ví dụ: Hàng hỏng, NSX giao thiếu...', border: OutlineInputBorder()), autofocus: true),
            ],
          ),
          actions: [
            TextButton(onPressed: () { Navigator.pop(context); setState(() { isScanning = true; barcodeResult = "Đã hủy do chưa nhập lý do thiếu hàng."; }); }, child: const Text('Hủy cất hàng', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                if (reasonController.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Bắt buộc phải nhập lý do!'), backgroundColor: Colors.red)); return; }
                setState(() {
                  pendingProduct = product; pendingQty = actualQty; pendingLot = lot; pendingExpiry = expiry; pendingReason = reasonController.text.trim(); // 🔴 Lưu lý do
                  isWaitingForLocation = true; isScanning = true;
                  barcodeResult = "🛒 Lô: $lot. Cất $actualQty cái (Báo cáo thiếu $shortage).\n👉 BƯỚC TIẾP THEO: Hãy quét mã KỆ HÀNG để cất vào!";
                });
                Navigator.pop(context);
              },
              child: const Text('Xác nhận & Đi tiếp', style: TextStyle(color: Colors.white)),
            )
          ],
        );
      }
    );
  }

  void _showExpectedItemsSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📜 Danh sách cần cất lên kệ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
              const Divider(height: 30),
              if (expectedItems.isEmpty) const Text('Đang tải dữ liệu hoặc phiếu trống...')
              else Expanded(
                  child: ListView.builder(
                    itemCount: expectedItems.length,
                    itemBuilder: (context, index) {
                      final item = expectedItems[index];
                      int remaining = item['expectedQuantity'] ?? 0;
                      int initial = initialQuantities[item['productId']] ?? remaining;
                      int putAway = initial - remaining; 
                      bool isDone = remaining <= 0;

                      return ListTile(
                        leading: Icon(Icons.inventory_2, color: isDone ? Colors.green : Colors.orange),
                        title: Text('${item['productName']}', style: TextStyle(fontWeight: FontWeight.bold, decoration: isDone ? TextDecoration.lineThrough : null)),
                        subtitle: Text('Đã cất: $putAway / Tổng: $initial ${item['unit']}\n(Còn lại cần cất: $remaining)', style: const TextStyle(color: Colors.blueGrey)),
                        trailing: isDone ? const Icon(Icons.check_circle, color: Colors.green) : const Icon(Icons.pending_actions, color: Colors.orange),
                      );
                    },
                  ),
                ),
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
        title: Text('Phiếu: ${widget.grnId} ${offlineQueue.isNotEmpty ? "(${offlineQueue.length} Offline)" : ""}'), 
        backgroundColor: isOfflineDemo ? Colors.orange : Colors.blueAccent, 
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: Icon(isOfflineDemo ? Icons.wifi_off : Icons.wifi), tooltip: 'Giả lập Mất mạng', onPressed: _toggleNetwork),
          IconButton(
            icon: Icon(isScanning ? Icons.videocam : Icons.videocam_off), 
            tooltip: isScanning ? 'Tạm dừng Camera' : 'Bật lại Camera',
            onPressed: () {
              setState(() {
                isScanning = !isScanning;
                if (!isScanning) barcodeResult = "Đã tạm dừng Camera để cho máy nghỉ ngơi.";
                else barcodeResult = "Camera đã bật. Đưa camera vào mã vạch.";
              });
            },
          ),
          IconButton(icon: const Icon(Icons.keyboard), onPressed: () { setState(() { isScanning = false; }); _showManualEntryDialog(); })
        ],
      ),
      body: Column(
        children: [
          if (isOfflineDemo) 
            Container(width: double.infinity, color: Colors.orangeAccent, padding: const EdgeInsets.all(5), child: const Text("⚠️ Đang ở chế độ Offline (Mất mạng)", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(
            flex: 2,
            child: isScanning 
                ? MobileScanner(onDetect: (capture) { for (final barcode in capture.barcodes) { if (barcode.rawValue != null && isScanning) { _processBarcode(barcode.rawValue!); break; } } })
                : Container(color: Colors.black, child: const Center(child: Text('Đã tạm dừng Camera', style: TextStyle(color: Colors.white)))),
          ),
          Expanded(
            flex: 1,
            child: Container(
              width: double.infinity, color: isWaitingForLocation ? Colors.orange[50] : Colors.white, padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Text(barcodeResult, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isWaitingForLocation ? Colors.orange[800] : Colors.blue), textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    if (isWaitingForLocation)
                       ElevatedButton.icon(onPressed: () => setState(() { isScanning = true; isWaitingForLocation = false; barcodeResult = "Đã hủy. Mời quét lại mã."; pendingReason = ""; }), icon: const Icon(Icons.refresh), label: const Text('Bắt đầu lại (Hủy bỏ)'))
                  ],
                ),
              ),
            ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _showExpectedItemsSheet, icon: const Icon(Icons.list_alt), label: const Text('Hàng cần quét'), backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
    );
  }
}