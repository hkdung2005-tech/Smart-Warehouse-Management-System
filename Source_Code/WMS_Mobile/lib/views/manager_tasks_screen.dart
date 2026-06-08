import 'package:flutter/material.dart';
import 'dart:convert';
import '../data/services/api_service.dart';
import 'create_grn_screen.dart';
import 'create_gin_screen.dart';

class ManagerTasksScreen extends StatefulWidget {
  final int managerId;
  const ManagerTasksScreen({Key? key, required this.managerId})
    : super(key: key);

  @override
  State<ManagerTasksScreen> createState() => _ManagerTasksScreenState();
}

class _ManagerTasksScreenState extends State<ManagerTasksScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();

  late Future<List<dynamic>> _ginsFuture;
  late Future<List<dynamic>> _grnsFuture;
  late Future<List<dynamic>> _sccsFuture; // 🔴 DATA CHO TAB KIỂM KÊ

  late TabController _tabController;

  Map<int, String> _productMap = {};
  Map<int, String> _unitMap = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
    ); // 🔴 ĐỔI THÀNH 3 TABS
    _tabController.addListener(() {
      setState(() {});
    });

    _loadProducts();
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    var products = await _apiService.getAllProducts();
    if (mounted) {
      setState(() {
        for (var p in products) {
          int id = p['productId'] ?? p['ProductId'];
          String name = p['productName'] ?? p['ProductName'];
          String unit = p['unitOfMeasure'] ?? p['UnitOfMeasure'] ?? 'cái';

          _productMap[id] = name;
          _unitMap[id] = unit;
        }
      });
    }
  }

  void _loadData() {
    setState(() {
      _ginsFuture = _apiService.getAllGins();
      _grnsFuture = _apiService.getAllGrns();
      _sccsFuture = _apiService.getAllSccs(); // 🔴 LOAD DATA KIỂM KÊ
    });
  }

  // ===============================================
  // 🔴 CÁC DIALOG XỬ LÝ KIỂM KÊ (SCC)
  // ===============================================

  // 1. TẠO PHIẾU MỚI
  void _handleCreateScc() async {
    String result = await _apiService.createScc(widget.managerId);
    if (result == "OK" || result.contains("✅")) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tạo Phiếu Kiểm Kê thành công!'),
          backgroundColor: Colors.green,
        ),
      );
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result), backgroundColor: Colors.red),
      );
    }
  }

  // 2. KHÓA KỆ & BẮT ĐẦU (NÂNG CẤP 3 LỰA CHỌN)
  void _showStartSccDialog(int sccId) {
    TextEditingController locController = TextEditingController();
    int countType = 0; // 0: Theo kệ, 1: Theo sản phẩm, 2: Toàn kho
    int? selectedProductId;

    // Load sẵn ID sản phẩm đầu tiên nếu danh sách không rỗng
    if (_productMap.isNotEmpty) {
      selectedProductId = _productMap.keys.first;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            backgroundColor: const Color(0xFF2C2C2C),
            title: const Text(
              'Phạm vi Kiểm kê',
              style: TextStyle(color: Colors.cyanAccent),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chọn phạm vi hàng hóa bạn muốn nhân viên đếm và khóa lại:',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 15),

                  // OPTION 0: THEO KỆ
                  RadioListTile<int>(
                    title: const Text(
                      'Theo Kệ hàng',
                      style: TextStyle(color: Colors.white),
                    ),
                    activeColor: Colors.cyanAccent,
                    value: 0,
                    groupValue: countType,
                    onChanged: (val) => setStateDialog(() => countType = val!),
                  ),
                  if (countType == 0)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 20,
                        right: 20,
                        bottom: 10,
                      ),
                      child: TextField(
                        controller: locController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: "Nhập mã Kệ (VD: LOC-C1)",
                          filled: true,
                          fillColor: const Color(0xFF3C3C3C),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                  // OPTION 1: THEO SẢN PHẨM
                  RadioListTile<int>(
                    title: const Text(
                      'Theo Sản phẩm',
                      style: TextStyle(color: Colors.white),
                    ),
                    activeColor: Colors.cyanAccent,
                    value: 1,
                    groupValue: countType,
                    onChanged: (val) => setStateDialog(() => countType = val!),
                  ),
                  if (countType == 1)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 20,
                        right: 20,
                        bottom: 10,
                      ),
                      child: DropdownButtonFormField<int>(
                        value: selectedProductId,
                        dropdownColor: const Color(0xFF3C3C3C),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFF3C3C3C),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: _productMap.entries.map((entry) {
                          return DropdownMenuItem<int>(
                            value: entry.key,
                            child: SizedBox(
                              width:
                                  150, // Giới hạn chiều rộng để tránh tràn viền
                              child: Text(
                                entry.value,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) =>
                            setStateDialog(() => selectedProductId = val),
                      ),
                    ),

                  // OPTION 2: TOÀN KHO
                  RadioListTile<int>(
                    title: const Text(
                      'Kiểm kê Toàn kho',
                      style: TextStyle(
                        color: Colors.orangeAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    activeColor: Colors.orangeAccent,
                    value: 2,
                    groupValue: countType,
                    onChanged: (val) => setStateDialog(() => countType = val!),
                  ),
                  if (countType == 2)
                    const Padding(
                      padding: EdgeInsets.only(left: 20, right: 20),
                      child: Text(
                        '⚠️ Cảnh báo: Lựa chọn này sẽ khóa TẤT CẢ các kệ hàng hiện có trong kho cho đến khi kiểm kê hoàn tất.',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent,
                ),
                onPressed: () async {
                  String? locCode;
                  int? prodId;

                  if (countType == 0) {
                    if (locController.text.trim().isEmpty) return;
                    locCode = locController.text.trim();
                  } else if (countType == 1) {
                    if (selectedProductId == null) return;
                    prodId = selectedProductId;
                  }

                  Navigator.pop(ctx);

                  // Gọi API với các tham số tương ứng
                  String result = await _apiService.startScc(
                    sccId,
                    widget.managerId,
                    locationCode: locCode,
                    productId: prodId,
                  );

                  if (result == "OK" || result.contains("✅")) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(result),
                        backgroundColor: Colors.green,
                      ),
                    );
                    _loadData();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(result),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                child: const Text(
                  'Khóa Kệ & Bắt đầu',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // 3. XEM KẾT QUẢ & CHỐT SỔ
  void _showReviewSccDialog(int sccId) async {
    List<dynamic> items = await _apiService.reviewScc(sccId);
    bool hasVariance = items.any((i) => i['variance'] != 0);
    TextEditingController noteController = TextEditingController();

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2C2C2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Kết quả Kiểm kê",
              style: TextStyle(
                color: Colors.cyanAccent,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: items.length,
                itemBuilder: (ctx, index) {
                  var item = items[index];
                  bool isPending = item['status'] == 'PENDING';
                  bool isDiff = item['variance'] != 0;
                  return Card(
                    color: const Color(0xFF3C3C3C),
                    child: ListTile(
                      title: Text(
                        '${item['productName']} (Kệ: ${item['locationCode']})',
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: isPending
                          ? const Text(
                              '⏳ Nhân viên chưa đếm',
                              style: TextStyle(color: Colors.orange),
                            )
                          : Text(
                              'Hệ thống: ${item['systemQty']} | Đếm được: ${item['countedQty']}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                      trailing: isDiff
                          ? Text(
                              'Lệch: ${item['variance']}',
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            )
                          : const Icon(Icons.check, color: Colors.green),
                    ),
                  );
                },
              ),
            ),
            if (hasVariance) ...[
              const SizedBox(height: 10),
              const Text(
                "⚠️ Phát hiện lệch tồn kho. Bắt buộc nhập giải trình:",
                style: TextStyle(color: Colors.orangeAccent),
              ),
              const SizedBox(height: 5),
              TextField(
                controller: noteController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "VD: Hàng thất thoát do rơi vỡ...",
                  filled: true,
                  fillColor: const Color(0xFF3C3C3C),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],

            // 🔴 NÂNG CẤP: CHIA THÀNH 2 NÚT (ĐẾM LẠI HOẶC CHỐT SỔ)
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orangeAccent,
                    ),
                    onPressed: () async {
                      if (noteController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Bắt buộc nhập lý do yêu cầu đếm lại!',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                      Navigator.pop(context);
                      String result = await _apiService.requestRecountScc(
                        sccId,
                        widget.managerId,
                        noteController.text.trim(),
                      );
                      if (result == "OK" ||
                          result.contains("đếm lại") ||
                          result.contains("✅")) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(result),
                            backgroundColor: Colors.green,
                          ),
                        );
                        _loadData();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(result),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    child: const Text(
                      'ĐẾM LẠI',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyanAccent,
                    ),
                    onPressed: () async {
                      if (hasVariance && noteController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Bắt buộc nhập lý do giải trình!'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                      Navigator.pop(context);
                      String result = await _apiService.completeScc(
                        sccId,
                        widget.managerId,
                        noteController.text.trim(),
                      );
                      if (result == "OK" || result.contains("🎉")) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(result),
                            backgroundColor: Colors.green,
                          ),
                        );
                        _loadData();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(result),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    child: const Text(
                      'CHỐT SỔ & MỞ KHÓA',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ===============================================
  // GIAO DIỆN CHÍNH
  // ===============================================

  void _showDetailsDialog(dynamic item, String type) {
    if (type == "SCC") return; // SCC không xem qua bảng này

    String detailText = "";
    String titleNumber = type == 'GIN'
        ? (item['ginNumber'] ??
              item['GinNumber'] ??
              'GIN-${item['ginId'] ?? item['GinId']}')
        : (item['grnNumber'] ??
              item['GrnNumber'] ??
              'GRN-${item['grnId'] ?? item['GrnId']}');

    String reason = "Không có ghi chú";
    if (type == 'GIN') {
      reason =
          item['reason'] ??
          item['Reason'] ??
          'Không có ghi chú / Không áp dụng';
    } else {
      reason =
          item['notes'] ?? item['Notes'] ?? 'Không có ghi chú / Không áp dụng';
    }

    try {
      if (type == "GIN" && (item['notes'] != null || item['Notes'] != null)) {
        String notesStr = item['notes'] ?? item['Notes'];
        var itemsList = jsonDecode(notesStr) as List<dynamic>;

        detailText = itemsList
            .map((i) {
              int pId = i['ProductId'] ?? i['productId'] ?? 0;
              int qty = i['Quantity'] ?? i['quantity'] ?? 0;
              String pName = _productMap[pId] ?? "Sản phẩm mới (ID: $pId)";
              String pUnit = _unitMap[pId] ?? "cái";

              return "📦 $pName\n   Số lượng: $qty $pUnit";
            })
            .join("\n\n");
      } else if (type == "GRN" &&
          (item['grnDetails'] != null || item['GrnDetails'] != null)) {
        var itemsList =
            (item['grnDetails'] ?? item['GrnDetails']) as List<dynamic>;

        detailText = itemsList
            .map((i) {
              int pId = i['ProductId'] ?? i['productId'] ?? 0;
              int qty = i['ExpectedQuantity'] ?? i['expectedQuantity'] ?? 0;
              String pName = _productMap[pId] ?? "Sản phẩm mới (ID: $pId)";
              String pUnit = _unitMap[pId] ?? "cái";

              return "📦 $pName\n   Số lượng: $qty $pUnit";
            })
            .join("\n\n");
      } else {
        detailText = "Không có chi tiết sản phẩm.";
      }
    } catch (e) {
      detailText = "Lỗi hiển thị chi tiết: Dữ liệu JSON không hợp lệ.";
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF2C2C2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                "Chi Tiết Phiếu $titleNumber",
                style: const TextStyle(
                  color: Color(0xFFDEFF9A),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "Lý do: $reason",
              style: const TextStyle(
                color: Colors.white70,
                fontStyle: FontStyle.italic,
              ),
            ),
            const Divider(color: Colors.grey),
            const SizedBox(height: 10),
            const Text(
              "DANH SÁCH SẢN PHẨM:",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              detailText,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A4A4A),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "ĐÓNG",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleAction(int id, String action, String type) async {
    TextEditingController reasonController = TextEditingController();
    int? selectedStaffId;
    List<dynamic> staffList = [];
    bool isStaffLoading = true;

    if (action == 'APPROVE' && type == 'GRN') {
      staffList = await _apiService.getAllStaffs();
      isStaffLoading = false;
      if (staffList.isNotEmpty) selectedStaffId = staffList[0]['userId'];
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            backgroundColor: const Color(0xFF2C2C2C),
            title: Text(
              action == 'APPROVE'
                  ? 'Duyệt Phiếu'
                  : action == 'COMPLETE'
                  ? 'Xác nhận Chốt sổ'
                  : 'Hủy Phiếu $type',
              style: const TextStyle(color: Colors.white),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (action == 'APPROVE' && type == 'GRN') ...[
                  const Text(
                    'Chọn nhân viên để đi cất hàng:',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 15),
                  isStaffLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFDEFF9A),
                          ),
                        )
                      : staffList.isEmpty
                      ? const Text(
                          "Không có nhân viên rảnh!",
                          style: TextStyle(color: Colors.redAccent),
                        )
                      : DropdownButtonFormField<int>(
                          value: selectedStaffId,
                          dropdownColor: const Color(0xFF3C3C3C),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFF3C3C3C),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          items: staffList.map<DropdownMenuItem<int>>((staff) {
                            return DropdownMenuItem<int>(
                              value: staff['userId'],
                              child: Text(
                                staff['fullName'] ?? staff['username'],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) =>
                              setStateDialog(() => selectedStaffId = val),
                        ),
                ],

                if (action == 'APPROVE' && type == 'GIN')
                  const Text(
                    'Hệ thống sẽ tự động chạy thuật toán FEFO để tìm hàng xuất và đẩy vào Pool chờ. Bạn xác nhận duyệt?',
                    style: TextStyle(color: Colors.orangeAccent),
                  ),

                if (action == 'COMPLETE')
                  const Text(
                    'Bạn có chắc chắn muốn chốt hoàn tất phiếu này?',
                    style: TextStyle(color: Colors.white70),
                  ),

                if (action == 'CANCEL') ...[
                  const Text(
                    'Hành động này không thể hoàn tác. Vui lòng nhập lý do hủy:',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: reasonController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "VD: Nhập sai số lượng...",
                      filled: true,
                      fillColor: const Color(0xFF3C3C3C),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Đóng', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: action == 'CANCEL'
                      ? Colors.red
                      : Colors.green,
                ),
                onPressed: () async {
                  if (action == 'CANCEL' &&
                      reasonController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Vui lòng nhập lý do hủy!'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }
                  if (action == 'APPROVE' &&
                      type == 'GRN' &&
                      selectedStaffId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Vui lòng chọn nhân viên!'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  Navigator.pop(ctx);
                  String result = "";

                  if (type == "GIN") {
                    if (action == 'APPROVE')
                      result = await _apiService.approveGin(
                        id,
                        widget.managerId,
                      );
                    else if (action == 'COMPLETE')
                      result = await _apiService.completeGin(
                        id,
                        widget.managerId,
                      );
                    else
                      result = await _apiService.cancelGin(
                        id,
                        widget.managerId,
                      );
                  } else {
                    if (action == 'APPROVE')
                      result = await _apiService.approveGrn(
                        id,
                        widget.managerId,
                        selectedStaffId!,
                      );
                    else if (action == 'COMPLETE')
                      result = await _apiService.closeGrn(id, widget.managerId);
                    else
                      result = await _apiService.rejectGrn(
                        id,
                        widget.managerId,
                        reasonController.text.trim(),
                      );
                  }

                  if (result == "OK" || result.contains("thành công")) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✅ $result'),
                        backgroundColor: Colors.green,
                      ),
                    );
                    _loadData();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(result),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                  }
                },
                child: const Text(
                  'Xác nhận',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Color _getStatusColor(String status) {
    if (status.contains("COMPLETED"))
      return Colors.green; // Bao gồm cả COMPLETED - Note
    switch (status) {
      case 'DRAFT':
        return Colors.grey;
      case 'PENDING':
        return Colors.grey; // Cho SCC
      case 'APPROVED':
        return Colors.blueAccent;
      case 'IN_PROGRESS':
        return Colors.orangeAccent;
      case 'REVIEW_REQUIRED':
        return Colors.redAccent;
      case 'PICKED':
        return Colors.purpleAccent;
      case 'CANCELED':
        return Colors.red;
      default:
        return Colors.white;
    }
  }

  Widget _buildList(Future<List<dynamic>> futureData, String type) {
    return RefreshIndicator(
      color: type == 'SCC'
          ? Colors.cyanAccent
          : (type == 'GIN' ? Colors.orangeAccent : const Color(0xFFDEFF9A)),
      backgroundColor: const Color(0xFF2C2C2C),
      onRefresh: () async => _loadData(),
      child: FutureBuilder<List<dynamic>>(
        future: futureData,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFDEFF9A)),
            );
          if (snapshot.hasError)
            return Center(
              child: Text(
                "Lỗi tải dữ liệu",
                style: const TextStyle(color: Colors.red),
              ),
            );

          var items = snapshot.data ?? [];
          if (items.isEmpty)
            return ListView(
              children: const [
                Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text(
                      "Không có phiếu nào",
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
              ],
            );

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              var item = items[index];
              int id = type == "SCC"
                  ? item['sccId']
                  : (type == "GIN" ? item['ginId'] : item['grnId']);
              String number = type == "SCC"
                  ? item['sccNumber']
                  : (type == "GIN"
                        ? item['ginNumber']
                        : item['grnNumber'] ?? 'GRN-$id');
              String status = item['status'];

              return Card(
                color: const Color(0xFF2C2C2C),
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  onTap: () => _showDetailsDialog(item, type),
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    backgroundColor: _getStatusColor(status).withOpacity(0.2),
                    child: Icon(
                      type == "SCC"
                          ? Icons.fact_check
                          : (type == "GIN"
                                ? Icons.local_shipping
                                : Icons.inventory_2),
                      color: _getStatusColor(status),
                    ),
                  ),
                  title: Text(
                    number,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Text(
                        "Trạng thái: $status",
                        style: TextStyle(
                          color: _getStatusColor(status),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  trailing: type == "SCC"
                      ? PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert,
                            color: Colors.white,
                          ),
                          color: const Color(0xFF3C3C3C),
                          onSelected: (value) {
                            if (value == 'START') _showStartSccDialog(id);
                            if (value == 'REVIEW')
                              _showReviewSccDialog(
                                id,
                              ); // Gọi hàm Review kết quả
                          },
                          itemBuilder: (BuildContext context) =>
                              <PopupMenuEntry<String>>[
                                if (status == 'PENDING')
                                  const PopupMenuItem<String>(
                                    value: 'START',
                                    child: Text(
                                      '🔒 Khóa kệ & Bắt đầu',
                                      style: TextStyle(
                                        color: Colors.cyanAccent,
                                      ),
                                    ),
                                  ),

                                // 🔴 ĐÃ SỬA: Thêm trạng thái REVIEW_REQUIRED và IN_PROGRESS vào đây
                                if (status == 'IN_PROGRESS' ||
                                    status == 'REVIEW_REQUIRED')
                                  const PopupMenuItem<String>(
                                    value: 'REVIEW',
                                    child: Text(
                                      '🔍 Xem kết quả & Xử lý',
                                      style: TextStyle(color: Colors.green),
                                    ),
                                  ),
                              ],
                        )
                      // MENU CHO GIN/GRN CŨ
                      : PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert,
                            color: Colors.white,
                          ),
                          color: const Color(0xFF3C3C3C),
                          onSelected: (value) => _handleAction(id, value, type),
                          itemBuilder: (BuildContext context) =>
                              <PopupMenuEntry<String>>[
                                if (status == 'DRAFT')
                                  const PopupMenuItem<String>(
                                    value: 'APPROVE',
                                    child: Text(
                                      '📝 Duyệt Phiếu',
                                      style: TextStyle(
                                        color: Colors.blueAccent,
                                      ),
                                    ),
                                  ),
                                if (status == 'PICKED' ||
                                    status == 'REVIEW_REQUIRED' ||
                                    status == 'IN_PROGRESS' ||
                                    status == 'APPROVED')
                                  const PopupMenuItem<String>(
                                    value: 'COMPLETE',
                                    child: Text(
                                      '✅ Chốt sổ phiếu',
                                      style: TextStyle(color: Colors.green),
                                    ),
                                  ),
                                if ((type == "GIN" &&
                                        status != 'COMPLETED' &&
                                        status != 'CANCELED') ||
                                    (type == "GRN" && status == 'DRAFT'))
                                  const PopupMenuItem<String>(
                                    value: 'CANCEL',
                                    child: Text(
                                      '❌ Hủy / Từ chối phiếu',
                                      style: TextStyle(color: Colors.redAccent),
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

  @override
  Widget build(BuildContext context) {
    // 🔴 THEO DÕI TAB HIỆN TẠI
    int currentTab = _tabController.index;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            isScrollable: true, // Cho phép lướt qua lại nếu Tabs quá dài
            indicatorColor: currentTab == 0
                ? const Color(0xFFDEFF9A)
                : (currentTab == 1 ? Colors.orangeAccent : Colors.cyanAccent),
            labelColor: currentTab == 0
                ? const Color(0xFFDEFF9A)
                : (currentTab == 1 ? Colors.orangeAccent : Colors.cyanAccent),
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(icon: Icon(Icons.download_rounded), text: 'PHIẾU NHẬP (GRN)'),
              Tab(icon: Icon(Icons.upload_rounded), text: 'PHIẾU XUẤT (GIN)'),
              Tab(
                icon: Icon(Icons.fact_check),
                text: 'KIỂM KÊ (SCC)',
              ), // 🔴 TAB MỚI
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildList(_grnsFuture, "GRN"),
                _buildList(_ginsFuture, "GIN"),
                _buildList(_sccsFuture, "SCC"), // 🔴 DANH SÁCH SCC
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: currentTab == 0
            ? const Color(0xFFDEFF9A)
            : (currentTab == 1 ? Colors.orangeAccent : Colors.cyanAccent),
        onPressed: () {
          if (currentTab == 0) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    CreateGrnScreen(managerId: widget.managerId),
              ),
            ).then((_) => _loadData());
          } else if (currentTab == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    CreateGinScreen(managerId: widget.managerId),
              ),
            ).then((_) => _loadData());
          } else {
            // 🔴 NÚT TẠO PHIẾU KIỂM KÊ (Chạy thẳng hàm CreateScc)
            _handleCreateScc();
          }
        },
        icon: const Icon(Icons.add, color: Colors.black),
        label: Text(
          currentTab == 0
              ? "Tạo Phiếu Nhập"
              : (currentTab == 1 ? "Tạo Phiếu Xuất" : "Tạo Phiếu Kiểm Kê"),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
