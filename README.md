# iOSVN · Zalỏ

**Zalỏ** (tên trong ứng dụng: **Zalỏ Business**) là bản Zalo tùy chỉnh cho iPhone của iOSVN: một thư viện (`ZaloTweak/`, tệp `ZaloPV.dylib`) tiêm vào IPA Zalo gốc, thêm công cụ bán hàng, chống thu hồi, chặn quảng cáo, tải ảnh/video, ghi âm cuộc gọi, hình nền video và giao diện Liquid Glass của iOS 26.

Đây là bản không chính thức. Bản quyền © 2026 iOSVN ([iosvn.com.vn](https://iosvn.com.vn)), phát hành theo giấy phép **GNU GPL phiên bản 3**. Hỏi đáp, báo lỗi, bản mới: kênh Telegram [t.me/ioscrackvn](https://t.me/ioscrackvn).

## Tải và cài đặt

1. Tải tệp IPA ở mục [Releases](https://github.com/iOSVNNews/Zalo-PV/releases) mới nhất, đối chiếu SHA-256 ghi trong bản phát hành.
2. Ký lại IPA bằng chứng chỉ của bạn (chứng chỉ nên có ít nhất một App Group để thông báo chạy được).
3. Bản dùng mã gói gốc `vn.com.vng.zingalo` nên sẽ thay Zalo App Store. Hãy sao lưu tin nhắn trước khi cài.

Trên màn hình chính ứng dụng tên **Zalỏ**.

## Mới nhất: 3.35.91

- **Bảng khi giữ vào một tên: hết hai thanh ở đầu và cuối bảng.** Danh sách trong bảng của Zalo có hai ô đệm mỏng tô màu đặc, giờ chúng trong suốt như phần còn lại.
- **Tên đoạn chat ở đầu trang hết nháy khi vừa mở.** Trong video quay màn hình, viên kính sau tên nhảy qua lại giữa sáng và tối gần chục lần trong nửa giây đầu. Lớp tô tối của kính iOS chập chờn lúc trang đang trượt vào; giờ phần tối là một lớp riêng, luôn đứng yên.
- **Giữ vào một tên trong Danh bạ hoặc danh sách đoạn chat: hết ám chữ.** Bảng hiện ra dùng kính mờ có nền riêng nên không còn đọc xuyên thấy tên bên dưới. Dòng đang giữ có nền che kín, tên, ảnh và nút gọi không còn hiện hai lần.
- **Hộp thoại và bảng kéo từ dưới lên** dùng cùng loại kính mờ đó.
- **Vào và ra đoạn chat bớt chớp:** viên kính ở đầu trang giãn ra từ ô tìm kiếm và thu về đó, thay vì đổi hình trong một khung. Với hình nền video, trang mới mở hiện đúng cảnh đang chạy thay vì nháy về cảnh đầu của video.
- **Nhật ký xuất ra giờ có dòng "flick".** Mod đã ghi chỗ kính chập chờn từ 3.35.83 nhưng bộ lọc lúc xuất lại bỏ mất. Thêm phần ghi từng bước của đầu trang khi vào và ra đoạn chat.
- **Thanh tìm kiếm không còn nhảy khi rời chat.** Viên kính dài của thanh chat từng nằm lại gần nửa giây rồi mới đổi thành ô tìm kiếm và hai nút tròn. Giờ nó đổi ngay trong lúc trang đang trượt.
- **Đổi biểu tượng ứng dụng** nhanh nhiều lần không còn báo lỗi, mod tự thử lại khi iOS bận.
- **Siêu cảm xúc** như Facebook VN: bạn thả cảm xúc ở tin nhắn, Nhật ký hoặc story thì cả đàn biểu tượng bay khắp màn hình, theo bộ bạn đang chọn. Tim văng tứ phía, like phun lên, haha lăn lộn, wow lao vào mặt, buồn đổ mưa, phẫn nộ nổ tung. Các biểu tượng còn lại bay theo tâm trạng của chúng. Bấm nhanh nhiều lần thì bung nhỏ hơn. Chỉ máy bạn thấy, bên kia vẫn nhận cảm xúc thường. Bật sẵn; tắt và xem thử ở Hình nền và kính → Trang trí → Bộ biểu tượng cảm xúc.
- **Tường nhà:** nút "Thích" và số người thả nằm gọn trong một viên kính, viên số bình luận không còn đè lên biểu tượng. Bài viết mờ dần ở thanh tab thay vì bị cắt ngang, và không chạy đè lên đồng hồ.
- **Thông báo "Bạn đã được xóa khỏi nhóm" chỉ hiện một lần.** Máy chủ báo lại vụ bị xoá cũ mỗi lần mở app, Zalo tưởng là mới nên hiện thanh thông báo nổi đè lên danh sách. Zalỏ nhớ nhóm đã báo và cho qua im lặng; vào lại nhóm rồi bị xoá lần nữa thì vẫn báo. Nhật ký xuất ra giờ ghi cả dòng "left groups".
- **Nhóm đã bị kick hoặc đã rời: xoá là mất hẳn.** Zalo chỉ hẹn xoá trong lúc thanh "Hoàn tác" còn hiện, và dựng lại dòng đó khi máy chủ báo lần nữa. Zalỏ nhớ những nhóm bạn đã xoá, ẩn ngay và dọn nốt lúc mở app. Bấm "Hoàn tác" vẫn lấy lại được; bị kick lần mới thì vẫn báo.
- **13 bộ biểu tượng cảm xúc** như Facebook VN (kẹo bóng, mèo, thỏ, kim cương, Tết, Noel...), mỗi bộ đủ cả 89 biểu tượng của Zalo, hiện ở hàng cảm xúc khi giữ tin nhắn, danh sách mở bằng dấu +, trên bong bóng và danh sách người thả. Chỉ máy bạn thấy, bên kia vẫn nhận cảm xúc thường.
- **Hiệu ứng theo mùa:** tuyết hoặc cánh hoa rơi vài giây khi mở app dịp Noel và Tết, bộ cảm xúc đổi theo. Có thể chọn mùa, tắt riêng phần rơi, hoặc tắt hẳn.
- **10 biểu tượng ứng dụng** do iOSVN vẽ.
- Cả ba nằm ở Zalỏ Business → Hình nền và kính → Trang trí.
- **Tường nhà:** tab đang chọn ("Nhật Ký", "Zalo Video") được bao bằng một viên sáng nằm gọn trong thanh kính, bỏ vạch trắng đè lên mép. Các thanh tab khác cũng vậy.
- **Thẻ đăng bài** còn đúng một lớp kính, không còn hai viền lồng nhau.
- **Nút báo có bài đăng mới** có kính.
- **Nhật ký ghi cả kính và nền bị chập chờn:** tấm nào hiện, ẩn hoặc nhảy cỡ liên tục trong 1,5 giây, ở màn nào, mấy lần.
- **Bớt khựng khi mở Danh bạ:** ba danh sách của trang này nằm chồng nhau, giờ chỉ gắn kính ngay cho danh sách đang thấy, hai cái dưới làm sau từng hàng một.
- **Rời app rồi quay lại không phải tô lại cả ứng dụng:** iOS chụp màn hình hai kiểu sáng và tối lúc rời app, mod tưởng đổi giao diện nên tô lại gần 4.000 khung hai lần. Kính cũng hết rụng vì chuyện này.
- Nhật ký ghi rõ mỗi lần khựng thì phần của Zalỏ chiếm bao nhiêu.
- **Kính cho ba chỗ còn sót:** nút "Đăng bài" nổi trên trang cá nhân, dòng "đang soạn tin" trong chat, nút tròn xám ở "Liên hệ hỗ trợ".
- **Danh bạ có kính đủ mọi hàng**, bật hay tắt Liquid LS đều giữ. Trước đây hai danh sách phụ chỉ được gắn kính một lần lúc mở, hàng hiện ra sau thì không có; bật Liquid LS xong là mất hết.
- **Không đặt hình nền:** các danh sách trong Danh bạ không còn chồng tên lên nhau.
- **Liquid LS nhìn rõ hơn:** kính có viền sáng mảnh như ZaloLiquidGlass của LSNguyen, thấy khác ngay khi bật.
- **Nhật ký xuất ra ít thông tin hơn:** chỉ giữ 12 giờ gần nhất và 40 dòng cuối về thông báo; bỏ mã nhóm ứng dụng, mã ảnh, tên tab, giờ bấm nút và việc có bật xem ẩn danh hay không. Tên người, tin nhắn, số điện thoại vốn đã không có.
- Danh sách nút trong nhật ký gọn hơn, không báo nhầm nút tự vẽ là thiếu kính.
- **Quét mã QR không còn văng app.** Lỗi do tính năng Màu nhấn: màu đã chọn bị giải phóng quá sớm, Zalo dùng lại khi vẽ khung quanh mã thì văng. Lỗi này có thể làm văng cả ở chỗ khác có màu xanh Zalo.
- **Công tắc "Liquid LS"** trong Hình nền & kính: bật lên thì mọi tấm kính chuyển sang kiểu của ZaloLiquidGlass (LSNguyen): kính trong hơn, viên bo tròn, nút nảy nhẹ khi chạm. Tắt thì về kính của Zalỏ.
- **Nhật ký ghi chi tiết mọi nút** của từng màn hình: tên lớp, chỗ, cỡ, màu nền, lệnh được gọi, có kính hay chưa. Không có chữ hay tên người.
- **Tường nhà:** bốn nút "Ảnh", "Video", "Album", "Nền chữ" nằm gọn trong thẻ, thẻ rộng bằng thẻ bài viết.
- Khi app văng, nhật ký chỉ ghi một dòng thay vì lặp lại hàng trăm lần.

Các bản trước: xem [CHANGELOG.md](CHANGELOG.md).

## Tính năng

Hầu hết tính năng bật/tắt được trong menu **Zalỏ Business**.

**Mở menu:** nút bánh răng nhỏ ở tab Cá nhân, thẻ "Zalỏ Business" đầu màn Cài đặt của Zalo, giữ lâu thanh tab, hoặc chạm 2 lần bằng 3 ngón. Trong khung chat có nút cặp hồ sơ nhỏ để gửi mẫu và lưu khách.

### Bán hàng
- **Sổ khách:** tên, số điện thoại, nhãn, ghi chú, đơn hàng, lịch hẹn có nhắc; lưu người đang chat vào sổ; xuất/nhập sao lưu.
- **Mẫu trả lời nhanh** có `{tên}`, gửi nhanh hoặc chèn vào ô chat.
- **Danh mục sản phẩm** (ảnh, giá, mô tả) gửi vào chat, **gửi tin theo nhãn** (tối đa 30 người mỗi lượt, cách nhau 6–12 giây), **giờ làm việc** cho tự trả lời, **thống kê bán hàng**.
- **Tự trả lời khi vắng:** trả lời tin 1-1 khi Zalo chạy nền (hoặc mọi lúc, tuỳ chọn), theo từ khoá hoặc tin vắng mặt, mỗi người một lần trong khoảng chờ.

### Tin nhắn và nội dung
- **Chống thu hồi:** giữ bản sao tin nhận; khi người gửi thu hồi, nội dung gốc hiện ngay trong bong bóng chat (màu cam) và được lưu vào danh sách riêng.
- **Chặn quảng cáo:** tin "Được tài trợ" ở danh sách chat, quảng cáo Nhật ký, Story quảng cáo, banner khuyến mãi, quảng cáo kênh Video.
- **Tải Story, ảnh, video:** nút ⬇︎ trên màn xem toàn màn hình và trên Zalo Video; mở nút Lưu có sẵn của Zalo cho Story/Nhật ký của người khác.
- **Gửi ảnh, video nguyên độ phân giải**, **mở link bằng Safari**, **xem Story ẩn danh**.
- **Gửi giọng nói từ video, nhạc:** nút "Video, nhạc" ngay trong bảng ghi âm, tối đa 5 phút, tiếng sát bản gốc, có nghe thử. **Lưu tin thoại ra tệp.**
- **Khoá từng trò chuyện** bằng Face ID hoặc mã PIN; danh sách chat và thông báo không hiện nội dung của chat đã khoá.
- **Giờ chính xác đến giây** dưới tin nhắn, **chạm hai lần để chép tin**.

### Cuộc gọi
- **Ghi âm cuộc gọi:** tự ghi khi cuộc gọi kết nối, có 2 tiếng bíp báo cho đầu bên kia; nghe lại (phát, tạm dừng, tua 10 giây), chia sẻ, vuốt để xoá.
- **Ghi hình cuộc gọi video**, và nút "Ghi" để bấm lúc nào ghi từ lúc đó. Rời Zalỏ vẫn ghi tiếp.
- **Phong cách cuộc gọi trên máy này:** ảnh/video nền khi đổ chuông và khi kết nối, nhạc chuông (cả khi ứng dụng ở nền), nhạc chờ, thẻ cá nhân.

### Giao diện
- **Liquid Glass của iOS 26:** thanh tab kính, dải kính trên thanh tiêu đề chat, viên kính sau các nút trên thanh tiêu đề, bong bóng tin nhắn kính, kính ô nhập tin nhắn. Ý tưởng từ ZaloLiquidGlass của LSNguyen; mã trong Zalỏ được viết riêng (`PVGlass.m`).
- **Hình nền ảnh hoặc video** riêng cho cả ứng dụng, khung chat và màn hình cuộc gọi, có làm dịu nền.
- **Phông chữ và cỡ chữ** (Google Fonts có tiếng Việt, hoặc tệp .ttf/.otf của bạn), **màu nhấn**, **tự phối màu biểu tượng** theo ảnh nền.
- **Riêng tư:** chế độ ẩn (Ghost Mode), che màn hình trong trình chuyển ứng dụng, hỏi trước khi gọi, ẩn tab Danh bạ/Khám phá/Nhật ký.

### Sao lưu
- **Sao lưu và khôi phục** tin nhắn, ảnh, video và cài đặt của Zalo thành một tệp, lưu vào Tệp, iCloud Drive hoặc nơi khác; **đặt mật khẩu** (AES-256) và **nhắc sao lưu** theo tuần hoặc tháng. Từ iOS 26 việc sao lưu vẫn chạy khi bạn thoát Zalỏ.

### Tiện ích
- **Lịch âm** Việt Nam, **dọn bộ nhớ đệm**, **chụp màn hình ảnh đại diện và ảnh bìa** (tắt sẵn).
- **Nhật ký lỗi** để gửi báo lỗi: không có tên người, nội dung tin, mã cuộc trò chuyện hay số tài khoản.

### Khôi phục zCloud
Khoá bảo vệ lưu bằng Apple nằm trong iCloud Keychain của riêng VNG, chỉ Zalo tải từ App Store đọc được. Trên bản ký lại, hãy khôi phục bằng **mã bảo vệ** hoặc **Google Drive**. Nếu chưa có mã, mở Zalo gốc để tạo hoặc đổi mã trước khi chuyển sang Zalỏ.

**Lưu ý:** tự trả lời, gửi tin theo nhãn, chống thu hồi và xem Story ẩn danh có thể trái điều khoản sử dụng của Zalo; bạn tự chịu rủi ro với tài khoản của mình. Chỉ ghi âm cuộc gọi khi các bên đồng ý. Kho mã không chứa mã nguồn của Zalo.

## Thông báo và chia sẻ tệp trên bản cài lại (ZaloCompat)

Tin nhắn Zalo được mã hoá đầu cuối: phần xử lý thông báo của Zalo (NotificationServiceExtension) giải mã bằng khoá lưu trong App Group và keychain dùng chung. Bản cài lại mất các nhóm này nên thông báo bị mất, phần chia sẻ tệp vào Zalo cũng lỗi. `ZaloCompat/` (`ZaloPVCompat.dylib`) được gắn vào Zalỏ **và mọi extension**, chuyển App Group, NSUserDefaults nhóm và keychain sang nhóm mà chứng chỉ ký cấp. Cần chứng chỉ có ít nhất một App Group.

Nguồn gốc: lớp tương thích lấy từ [zxPluginsInject](https://github.com/asdfzxcvbn/zxPluginsInject) (asdfzxcvbn) qua Facebook VN (GPL-3.0), iOSVN chỉnh cho Zalo.

## Build

Cần [Theos](https://theos.dev). Trong `ZaloTweak/` chạy `make FINALPACKAGE=1` để có `ZaloPV.dylib`, trong `ZaloCompat/` để có `ZaloPVCompat.dylib`; đóng gói bằng `Packaging/build-ipa.sh`. GitHub Actions build hai thư viện này và chạy thử trên trình giả lập. Chi tiết kỹ thuật (các lớp/hàm Zalo được hook) ở [`ZaloTweak/README.md`](ZaloTweak/README.md). Tên tệp `ZaloPV.dylib`, `ZaloPVCompat.dylib` và tên kho mã giữ nguyên để không làm hỏng đường nạp thư viện.

## Giấy phép và bản quyền

Bản quyền © 2026 iOSVN ([iosvn.com.vn](https://iosvn.com.vn)) — nhóm phát triển iOSVNNews.

Chương trình này là phần mềm tự do: bạn có thể phân phối lại và/hoặc sửa đổi theo các điều khoản của **Giấy phép Công cộng GNU (GNU General Public License) phiên bản 3** do Free Software Foundation công bố, hoặc (tuỳ bạn chọn) bất kỳ phiên bản nào mới hơn.

Chương trình được phân phối với hy vọng sẽ hữu ích nhưng **KHÔNG CÓ BẤT KỲ BẢO ĐẢM NÀO**, kể cả bảo đảm ngầm định về khả năng thương mại hay sự phù hợp cho một mục đích cụ thể. Xem toàn văn giấy phép (tiếng Anh, bản có giá trị pháp lý) trong tệp [`LICENSE`](LICENSE) hoặc tại <https://www.gnu.org/licenses/gpl-3.0.html>.

Tóm tắt nghĩa vụ khi dùng lại mã:

- Giữ nguyên thông báo bản quyền và giấy phép này trong mã nguồn.
- Bản phân phối (kể cả IPA/dylib đã sửa) phải kèm hoặc công khai **mã nguồn đầy đủ** theo cùng giấy phép GPLv3.
- Ghi rõ bạn đã thay đổi những gì và khi nào.

**Mã của bên thứ ba:**

- Cách chống thu hồi tham khảo hướng tiếp cận của ZaloTool (BVN); không sao chép mã.
- `ZaloCompat/` (App Group, NSUserDefaults nhóm, keychain) lấy từ zxPluginsInject (asdfzxcvbn) qua Facebook VN (GPL-3.0), iOSVN chỉnh cho Zalo.
- Đổi video TS sang MP4 dùng FFmpeg 7.1.6 (LGPL 2.1, chỉ demuxer mpegts / muxer mp4, không mạng), mã nguồn: https://github.com/FFmpeg/FFmpeg/tree/bfc1195a2bc9b3d88cd4d1fddfb23193a6ef08ee
- Chuyển hướng hàm C (`PVRebind.c`) do iOSVN tự viết, không dùng thư viện ngoài.

**Thương hiệu:** Zalo là thương hiệu của Công ty Cổ phần VNG. Dự án này độc lập, không liên kết, không được VNG tài trợ hay xác nhận.
