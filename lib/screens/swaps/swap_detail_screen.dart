import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/swap_model.dart';
import '../../models/book_model.dart';
import '../../providers/swap_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../chat/chat_detail_screen.dart';

class SwapDetailScreen extends StatefulWidget {
  final SwapOffer offer;

  const SwapDetailScreen({super.key, required this.offer});

  @override
  State<SwapDetailScreen> createState() => _SwapDetailScreenState();
}

class _SwapDetailScreenState extends State<SwapDetailScreen> {
  bool _isLoading = false;
  BookModel? _requestedBook;
  BookModel? _offeredBook;
  bool _booksLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    final bookProvider = Provider.of<BookProvider>(context, listen: false);

    setState(() {
      _isLoading = true;
    });

    try {
      // Get both books from the provider
      final requestedBook = bookProvider.getBookById(widget.offer.requestedBookId);
      final offeredBook = bookProvider.getBookById(widget.offer.offeredBookId);

      if (mounted) {
        setState(() {
          _requestedBook = requestedBook;
          _offeredBook = offeredBook;
          _booksLoaded = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _booksLoaded = true;
        });
      }
    }
  }

  Widget _buildBookImage(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        height: 200,
        color: const Color(0xFF8B4513),
        child: const Center(
          child: Icon(Icons.book, color: Colors.white, size: 80),
        ),
      );
    }

    try {
      final Uint8List imageBytes = base64Decode(imageUrl);
      return Image.memory(
        imageBytes,
        height: 200,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 200,
            color: Colors.grey[300],
            child: const Center(child: Icon(Icons.book, size: 80)),
          );
        },
      );
    } catch (e) {
      return Container(
        height: 200,
        color: Colors.grey[300],
        child: const Center(child: Icon(Icons.book, size: 80)),
      );
    }
  }

  Widget _buildBookCard(BookModel? book, String label, {bool isPrimary = false}) {
    if (book == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.book, size: 50, color: Colors.grey),
                const SizedBox(height: 8),
                Text(
                  '$label not available',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: isPrimary ? 6 : 3,
      color: isPrimary ? const Color(0xFFE8B44D).withOpacity(0.1) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: _buildBookImage(book.imageUrl),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  book.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'by ${book.author}',
                  style: TextStyle(
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.star, size: 18, color: Color(0xFFE8B44D)),
                    const SizedBox(width: 4),
                    Text('Condition: ${book.conditionString}'),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.person, size: 18, color: Color(0xFF1E1E3F)),
                    const SizedBox(width: 4),
                    Text('Owner: ${book.ownerName}'),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.circle, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      book.isAvailable ? 'Available' : 'In Swap',
                      style: TextStyle(
                        color: book.isAvailable ? Colors.green : Colors.orange,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _acceptOffer() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Accept Swap Offer?'),
        content: const Text(
          'Are you sure you want to accept this swap offer? '
              'Both books will be marked as swapped and unavailable for other offers.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Accept',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    final swapProvider = Provider.of<SwapProvider>(context, listen: false);
    final error = await swapProvider.updateSwapStatus(
      widget.offer.id,
      SwapStatus.accepted,
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Swap offer accepted! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _rejectOffer() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Swap Offer?'),
        content: const Text(
          'Are you sure you want to reject this swap offer? '
              'Both books will remain available for other swap offers.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Reject',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    final swapProvider = Provider.of<SwapProvider>(context, listen: false);
    final error = await swapProvider.updateSwapStatus(
      widget.offer.id,
      SwapStatus.rejected,
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Swap offer rejected'),
            backgroundColor: Colors.orange,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  void _openChat() async {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      // Use the getChatById method
      final chat = chatProvider.getChatById(widget.offer.chatId);

      if (chat != null && chat.id.isNotEmpty) {
        final otherUserId = chat.participants.firstWhere(
              (id) => id != authProvider.user?.uid,
          orElse: () => '',
        );

        final otherUserName = chat.participantNames[otherUserId] ?? 'Unknown User';

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                chat: chat,
                otherUserName: otherUserName,
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Chat not found. Please try again later.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening chat: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildCompletedSwapInfo() {
    final authProvider = Provider.of<AuthProvider>(context);
    final isReceiver = authProvider.user?.uid == widget.offer.ownerId;

    // Determine which book the current user receives
    final receivedBook = isReceiver ? _requestedBook : _offeredBook;
    final giverName = isReceiver ? widget.offer.requesterName : widget.offer.ownerName;

    return Card(
      color: Colors.green.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 24),
                SizedBox(width: 8),
                Text(
                  'Swap Completed Successfully!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'You received:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (receivedBook != null)
              ListTile(
                leading: Container(
                  width: 40,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B4513),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: receivedBook.imageUrl != null && receivedBook.imageUrl!.isNotEmpty
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.memory(
                      base64Decode(receivedBook.imageUrl!),
                      fit: BoxFit.cover,
                    ),
                  )
                      : const Icon(Icons.book, color: Colors.white, size: 20),
                ),
                title: Text(
                  receivedBook.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'by ${receivedBook.author}',
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
              )
            else
              const ListTile(
                leading: Icon(Icons.book, color: Colors.grey),
                title: Text(
                  'Book details unavailable',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'From: $giverName',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'Completed on: ${_formatDate(widget.offer.createdAt)}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    final isReceiver = authProvider.user?.uid == widget.offer.ownerId;
    final isPending = widget.offer.status == SwapStatus.pending;
    final isAccepted = widget.offer.status == SwapStatus.accepted;

    if (_isLoading) {
      return const Scaffold(
        appBar: null,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading swap details...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Swap Details'),
        backgroundColor: const Color(0xFF1E1E3F),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat),
            onPressed: _openChat,
            tooltip: 'Open Chat',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Badge
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: widget.offer.status == SwapStatus.pending
                      ? Colors.orange
                      : widget.offer.status == SwapStatus.accepted
                      ? Colors.green
                      : Colors.red,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.offer.statusString.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Completed Swap Info (only for accepted swaps)
            if (isAccepted) ...[
              _buildCompletedSwapInfo(),
              const SizedBox(height: 24),
            ],

            // Swap Direction Indicator
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        isReceiver ? 'You Receive' : 'You Offer',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E1E3F),
                        ),
                      ),
                      Text(
                        isReceiver
                            ? _requestedBook?.title ?? 'Book'
                            : _offeredBook?.title ?? 'Book',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.swap_horiz, size: 32, color: Color(0xFFE8B44D)),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        isReceiver ? 'You Give' : 'You Get',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E1E3F),
                        ),
                      ),
                      Text(
                        isReceiver
                            ? _offeredBook?.title ?? 'Book'
                            : _requestedBook?.title ?? 'Book',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Book Cards
            _buildBookCard(
              isReceiver ? _requestedBook : _offeredBook,
              isReceiver ? 'You Receive' : 'You Offer',
              isPrimary: true,
            ),
            const SizedBox(height: 16),
            _buildBookCard(
              isReceiver ? _offeredBook : _requestedBook,
              isReceiver ? 'You Give' : 'You Get',
            ),
            const SizedBox(height: 24),

            // Participants Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Swap Participants',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.person_outline, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('Requester: ${widget.offer.requesterName}'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.person, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('Owner: ${widget.offer.ownerName}'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('Created: ${_formatDate(widget.offer.createdAt)}'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons (only for receiver and pending status)
            if (isReceiver && isPending) ...[
              ElevatedButton.icon(
                onPressed: _acceptOffer,
                icon: const Icon(Icons.check_circle, color: Colors.white),
                label: const Text('Accept Swap Offer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _rejectOffer,
                icon: const Icon(Icons.cancel, color: Colors.red),
                label: const Text('Reject Swap Offer'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
            ] else if (!isReceiver && isPending)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Waiting for the owner to respond...',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

            // Chat Button
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _openChat,
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Open Chat'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}