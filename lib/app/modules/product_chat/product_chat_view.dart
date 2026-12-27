import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_assets.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';
import '../../widgets/product_card.dart';
import 'product_chat_controller.dart';

class ProductChatView extends GetView<ProductChatController> {
  const ProductChatView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLottieAnimation(
              assetPath: AppAssets.chatbotAssistant,
              width: 34,
              height: 34,
              semanticLabel: 'Assistant avatar',
              fallbackIcon: Icons.smart_toy_outlined,
            ),
            SizedBox(width: 8),
            Text('Product Assistant'),
          ],
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Language',
            onSelected: controller.setLanguage,
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'en', child: Text('English')),
              PopupMenuItem(value: 'hi', child: Text('हिन्दी')),
              PopupMenuItem(value: 'hinglish', child: Text('Hinglish')),
            ],
            icon: const Icon(Icons.language_rounded, size: 20),
          ),
          IconButton(
            tooltip: 'New chat',
            onPressed: controller.resetConversation,
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Obx(
                  () => ListView.builder(
                    controller: controller.scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    itemCount: controller.messages.length +
                        (controller.isTyping.value ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == controller.messages.length) {
                        return _typingBubble(palette);
                      }
                      final m = controller.messages[index];
                      return _bubble(context, m, palette);
                    },
                  ),
                ),
              ),
            ),
          ),
          Obx(() => _quickPromptsBar(context, palette)),
          _inputBar(context, palette),
        ],
      ),
    );
  }

  Widget _quickPromptsBar(BuildContext context, AppPalette palette) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: controller.quickPrompts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final prompt = controller.quickPrompts[index];
          return ActionChip(
            label: Text(
              prompt,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            backgroundColor: palette.surfaceAlt,
            side: BorderSide(color: palette.border),
            onPressed: () => controller.send(prompt),
          );
        },
      ),
    );
  }

  Widget _bubble(BuildContext context, ChatMessage m, AppPalette palette) {
    final isUser = m.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.86,
        ),
        child: Column(
          crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: isUser
                    ? AppColors.primary
                    : m.isError
                        ? AppColors.error.withValues(alpha: 0.1)
                        : palette.surfaceAlt,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
                border: isUser
                    ? null
                    : Border.all(
                        color: m.isError
                            ? AppColors.error.withValues(alpha: 0.35)
                            : palette.border,
                      ),
              ),
              child: Text(
                m.text,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.38,
                  color: isUser ? Colors.white : palette.textPrimary,
                ),
              ),
            ),
            if (m.quickReplies.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: m.quickReplies.map((reply) {
                  return ActionChip(
                    label: Text(reply, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    backgroundColor: palette.surfaceAlt,
                    side: BorderSide(color: palette.border),
                    onPressed: () => controller.send(reply),
                  );
                }).toList(),
              ),
            ],
            if (m.products.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 248,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: m.products.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => SizedBox(
                    width: 162,
                    child: ProductCard(
                      product: m.products[i],
                      heroEnabled: false,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _typingBubble(AppPalette palette) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: palette.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const AppInlineLoader(
          assetPath: AppAssets.chatbotAssistant,
          size: 22,
          label: 'Searching catalog...',
        ),
      ),
    );
  }

  Widget _inputBar(BuildContext context, AppPalette palette) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller.inputController,
                textInputAction: TextInputAction.send,
                onSubmitted: controller.send,
                decoration: InputDecoration(
                  hintText: 'Ask about products, deals, orders...',
                  filled: true,
                  fillColor: palette.surfaceAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: () => controller.send(controller.inputController.text),
              icon: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
