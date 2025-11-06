import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/book_model.dart';
import '../../providers/book_provider.dart';
import '../../providers/swap_provider.dart';
import '../../providers/chat_provider.dart';

class SelectBookForSwapScreen extends StatefulWidget {
  final BookModel requestedBook;

  const SelectBookForSwapScreen({super.key, required this.requestedBook});

  @override
  State<SelectBookForSwapScreen> createState() =>
      _SelectBookForSwapScreenState();
}

class _SelectBookForSwapScreenState extends State<SelectBookForSwapScreen> {
  BookModel? _selectedBook;
  bool _isLoading = false;

  Future<void> _submitSwapOffer() async {
    if (_selectedBook == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a book to offer for the swap.'),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final swapProvider = Provider.of<SwapProvider>(context, listen: false);
    final bookProvider = Provider.of<BookProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    final error = await swapProvider.createSwapOffer(
      requestedBookId: widget.requestedBook.id,
      offeredBookId: _selectedBook!.id,
      bookProvider: bookProvider,
      chatProvider: chatProvider,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Swap offer sent successfully!'),
              backgroundColor: Colors.green),
        );
        // Navigate back to the main screen or a confirmation screen
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookProvider = Provider.of<BookProvider>(context);
    final myAvailableBooks =
        bookProvider.myBooks.where((book) => book.isAvailable).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Your Book'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'You are requesting: ${widget.requestedBook.title} by ${widget.requestedBook.author}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E1E3F),
              ),
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Select one of your available books to offer:',
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
          ),
          Expanded(
            child: myAvailableBooks.isEmpty
                ? const Center(
                    child: Text(
                      'You have no available books to offer.',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: myAvailableBooks.length,
                    itemBuilder: (context, index) {
                      final book = myAvailableBooks[index];
                      final isSelected = _selectedBook?.id == book.id;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        color: isSelected
                            ? const Color(0xFFE8B44D).withOpacity(0.3)
                            : Colors.white,
                        child: ListTile(
                          onTap: () {
                            setState(() {
                              _selectedBook = book;
                            });
                          },
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: book.imageUrl != null
                                ? CachedNetworkImage(
                                    imageUrl: book.imageUrl!,
                                    width: 50,
                                    height: 70,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 50,
                                    height: 70,
                                    color: Colors.grey[300],
                                    child: const Icon(Icons.book),
                                  ),
                          ),
                          title: Text(book.title),
                          subtitle: Text(book.author),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle,
                                  color: Colors.green)
                              : null,
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _submitSwapOffer,
                    child: const Text('Confirm Swap Offer'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
