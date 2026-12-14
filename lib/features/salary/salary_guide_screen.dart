import 'package:flutter/material.dart';
import '../../styles/index.dart';

class SalaryGuideScreen extends StatelessWidget {
  const SalaryGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hướng dẫn & Thuật ngữ Lương')),
      body: ListView(
        padding: CommonStyle.screenPadding,
        children: [
          _buildSection(
            context,
            title: '1. Lương Gross và Lương Net là gì?',
            body:
                '• Lương Gross (Tổng thu nhập): Là tổng số tiền công ty trả cho bạn trước khi trừ các khoản bảo hiểm bắt buộc và thuế thu nhập cá nhân (TNCN).\n'
                '• Lương Net (Thực nhận): Là số tiền thực tế chảy vào túi / tài khoản của bạn sau khi đã trừ BHXH, BHYT, BHTN và thuế TNCN.\n'
                '• Ví dụ: Thỏa thuận Gross 20,000,000₫ → Trừ bảo hiểm (10.5% = 2,100,000₫) và thuế TNCN (khoảng 345,000₫ nếu không có người phụ thuộc) → Thực nhận (Net) ≈ 17,555,000₫.',
          ),
          _buildSection(
            context,
            title: '2. Các khoản Bảo hiểm bắt buộc (10.5%)',
            body:
                'Người lao động thường đóng tổng cộng 10.5% trên mức lương đóng bảo hiểm:\n'
                '• BHXH (Bảo hiểm xã hội): 8%\n'
                '• BHYT (Bảo hiểm y tế): 1.5%\n'
                '• BHTN (Bảo hiểm thất nghiệp): 1%\n'
                'Lưu ý: Nhiều công ty đóng bảo hiểm trên lương cơ bản (không gồm phụ cấp) hoặc mức tối thiểu vùng, chứ không phải toàn bộ Gross. App cho phép mày nhập riêng "Lương đóng bảo hiểm" hoặc tắt hẳn nếu làm tự do/thử việc.',
          ),
          _buildSection(
            context,
            title: '3. Cách tính Tăng ca (OT) và phần được miễn thuế',
            body:
                '• Ngày thường: 150% (1.5x) đơn giá giờ.\n'
                '• Ngày nghỉ cuối tuần: 200% (2.0x) đơn giá giờ.\n'
                '• Ngày lễ, Tết: 300% (3.0x) đơn giá giờ.\n'
                '• Đơn giá giờ = (Lương cơ bản / Số ngày công chuẩn) / Số giờ làm 1 ngày (thường là 8h).\n'
                '• Theo luật thuế VN: Phần tiền OT trả cao hơn mức bình thường (tức phần chênh 0.5x ngày thường, 1.0x cuối tuần, 2.0x ngày lễ) được MIỄN thuế TNCN. Chỉ phần 1.0x gốc mới tính vào thu nhập chịu thuế.',
          ),
          _buildSection(
            context,
            title: '4. Giảm trừ gia cảnh & Thuế TNCN lũy tiến 7 bậc',
            body:
                'Trước khi tính thuế, thu nhập của bạn được trừ đi:\n'
                '• Bảo hiểm bắt buộc (10.5%).\n'
                '• Giảm trừ bản thân: mặc định 11,000,000₫ / tháng (có thể tự sửa trong app nếu quy định thay đổi).\n'
                '• Giảm trừ người phụ thuộc: mặc định 4,400,000₫ / người / tháng.\n\n'
                'Phần còn lại gọi là "Thu nhập tính thuế", áp vào 7 bậc lũy tiến:\n'
                '• Bậc 1 (đến 5 triệu): 5%\n'
                '• Bậc 2 (trên 5 - 10 triệu): 10%\n'
                '• Bậc 3 (trên 10 - 18 triệu): 15%\n'
                '• Bậc 4 (trên 18 - 32 triệu): 20%\n'
                '• Bậc 5 (trên 32 - 52 triệu): 25%\n'
                '• Bậc 6 (trên 52 - 80 triệu): 30%\n'
                '• Bậc 7 (trên 80 triệu): 35%',
          ),
          _buildSection(
            context,
            title: '5. Tạm ứng & Thực lĩnh cuối kỳ',
            body:
                'Nếu giữa tháng bạn có ứng trước một khoản (Tạm ứng), số tiền này không làm thay đổi lương Gross/Net hay thuế của cả tháng, mà chỉ trừ vào số tiền thực lĩnh cuối kỳ khi chốt bảng lương để ghi nhận đúng vào ví.',
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: CommonStyle.gapMd),
      child: Padding(
        padding: const EdgeInsets.all(CommonStyle.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: SalaryStyle.guideTermTitle),
            const SizedBox(height: CommonStyle.gapXs),
            Text(body, style: SalaryStyle.guideBody),
          ],
        ),
      ),
    );
  }
}
