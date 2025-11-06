import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/book_provider.dart';
import '../../providers/swap_provider.dart';
import '../../models/book_model.dart';
import '../../models/swap_model.dart';
import '../books/post_book_screen.dart';
import '../books/edit_book_screen.dart';

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bookProvider = Provider.of<BookProvider>(context);
    final swapProvider = Provider.of<SwapProvider>(context);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Listings'),
          bottom: const TabBar(
            indicatorColor: Color(0xFFE8B44D),
            labelColor: Color(0xFFE8B44D),
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'My Books'),
              Tab(text: 'My Offers'),
              Tab(text: 'Received'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _MyBooksTab(books: bookProvider.myBooks),
            _MyOffersTab(offers: swapProvider.myOffers),
            _ReceivedOffersTab(offers: swapProvider.receivedOffers),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PostBookScreen()),
            );
          },
          backgroundColor: const Color(0xFFE8B44D),
          child: const Icon(Icons.add, color: Color(0xFF1E1E3F)),
        ),
      ),
    );
  }
}

class _MyBooksTab extends StatelessWidget {
  final List<BookModel> books;

  const _MyBooksTab({required this.books});

  @override
  Widget build(BuildContext context) {
    if (books.isEmpty) {
      return const Center(
        child: Text('No books posted yet', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: books.length,
      itemBuilder: (context, index) {
        final book = books[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: book.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: book.imageUrl!,
                      width: 60,
                      height: 80,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        width: 60,
                        height: 80,
                        color: Colors.grey[300],
                        child: const Icon(Icons.book, size: 30),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        width: 60,
                        height: 80,
                        color: Colors.grey[300],
                        child: const Icon(Icons.book, size: 30),
                      ),
                    )
                  : Container(
                      width: 60,
                      height: 80,
                      color: const Color(0xFF8B4513),
                      child: const Icon(Icons.book, color: Colors.white),
                    ),
            ),
            title: Text(book.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.author),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: book.isAvailable ? Colors.green : Colors.grey,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    book.isAvailable ? 'Available' : 'In Swap',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditBookScreen(book: book),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteBook(context, book),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _deleteBook(BuildContext context, BookModel book) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Book'),
        content: const Text('Are you sure you want to delete this book?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      final bookProvider = Provider.of<BookProvider>(context, listen: false);
      final error = await bookProvider.deleteBook(book.id);

      if (error != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      }
    }
  }
}

class _MyOffersTab extends StatelessWidget {
  final List<SwapOffer> offers;

  const _MyOffersTab({required this.offers});

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) {
      return const Center(
        child: Text('No swap offers sent yet', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: offers.length,
      itemBuilder: (context, index) {
        final offer = offers[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: _getStatusIcon(offer.status),
            title: Text('Swap with ${offer.ownerName}'),
            subtitle: Text('Status: ${offer.statusString}'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // Navigate to swap details or chat
            },
          ),
        );
      },
    );
  }

  Widget _getStatusIcon(SwapStatus status) {
    switch (status) {
      case SwapStatus.pending:
        return const Icon(Icons.hourglass_empty, color: Colors.orange, size: 32);
      case SwapStatus.accepted:
        return const Icon(Icons.check_circle, color: Colors.green, size: 32);
      case SwapStatus.rejected:
        return const Icon(Icons.cancel, color: Colors.red, size: 32);
    }
  }
}

class _ReceivedOffersTab extends StatelessWidget {
  final List<SwapOffer> offers;

  const _ReceivedOffersTab({required this.offers});

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) {
      return const Center(
        child: Text('No swap offers received yet', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: offers.length,
      itemBuilder: (context, index) {
        final offer = offers[index];
        final isPending = offer.status == SwapStatus.pending;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _getStatusIcon(offer.status),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'From: ${offer.requesterName}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Status: ${offer.statusString}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isPending) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _handleSwapResponse(
                            context,
                            offer,
                            SwapStatus.accepted,
                          ),
                          icon: const Icon(Icons.check),
                          label: const Text('Accept'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _handleSwapResponse(
                            context,
                            offer,
                            SwapStatus.rejected,
                          ),
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _getStatusIcon(SwapStatus status) {
    switch (status) {
      case SwapStatus.pending:
        return const Icon(Icons.hourglass_empty, color: Colors.orange, size: 32);
      case SwapStatus.accepted:
        return const Icon(Icons.check_circle, color: Colors.green, size: 32);
      case SwapStatus.rejected:
        return const Icon(Icons.cancel, color: Colors.red, size: 32);
    }
  }

  Future<void> _handleSwapResponse(
    BuildContext context,
    SwapOffer offer,
    SwapStatus newStatus,
  ) async {
    final swapProvider = Provider.of<SwapProvider>(context, listen: false);
    final error = await swapProvider.updateSwapStatus(offer.id, newStatus);

    if (context.mounted) {
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus == SwapStatus.accepted
                  ? 'Swap offer accepted! 🎉'
                  : 'Swap offer rejected',
            ),
            backgroundColor: newStatus == SwapStatus.accepted
                ? Colors.green
                : Colors.orange,
          ),
        );
      }
    }
  }
}
