import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/book_model.dart';
import '../../providers/auth_provider.dart';
import '../books/select_book_for_swap_screen.dart';

class BookDetailScreen extends StatelessWidget {
  final BookModel book;

  const BookDetailScreen({super.key, required this.book});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isMyBook = authProvider.user?.uid == book.ownerId;

    return Scaffold(
      appBar: AppBar(
        title: Text(book.title),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBookImage(book.imageUrl),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E1E3F),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'by ${book.author}',
                    style: TextStyle(
                      fontSize: 20,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey[700],
                    ),
                  ),
                  const Divider(height: 30),
                  _buildDetailRow(
                    'Condition',
                    book.conditionString,
                    Icons.star,
                  ),
                  _buildDetailRow(
                    'Owner',
                    book.ownerName,
                    Icons.person,
                  ),
                  _buildDetailRow(
                    'Availability',
                    book.isAvailable ? 'Available for Swap' : 'In Pending Swap',
                    book.isAvailable ? Icons.check_circle : Icons.hourglass_empty,
                    color: book.isAvailable ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(height: 30),
                  if (!isMyBook && book.isAvailable)
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SelectBookForSwapScreen(
                              requestedBook: book,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.swap_horiz, color: Color(0xFF1E1E3F)),
                      label: const Text('Request Swap'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    )
                  else if (isMyBook)
                    const Center(
                      child: Text(
                        'This is your book.',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    )
                  else
                    const Center(
                      child: Text(
                        'This book is currently involved in a swap offer.',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.orange,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookImage(String? imageUrl) {
    return Container(
      height: 300,
      width: double.infinity,
      color: Colors.grey[200],
      child: imageUrl != null
          ? CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  const Center(child: CircularProgressIndicator()),
              errorWidget: (context, url, error) => Container(
                color: const Color(0xFF8B4513),
                child: const Center(
                    child: Icon(Icons.book, color: Colors.white, size: 80)),
              ),
            )
          : Container(
              color: const Color(0xFF8B4513),
              child: const Center(
                  child: Icon(Icons.book, color: Colors.white, size: 80)),
            ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon,
      {Color color = const Color(0xFF1E1E3F)}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Text(
            '$label:',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
