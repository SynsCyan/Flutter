import 'package:material_ui/material_ui.dart';
import 'raven_merchant_controller.dart';

class RavenMerchantPage extends StatefulWidget {
  const RavenMerchantPage({super.key});

  @override
  State<RavenMerchantPage> createState() => _RavenMerchantPageState();
}

class _RavenMerchantPageState extends State<RavenMerchantPage> {
  late final RavenMerchantController _controller;

  @override
  void initState() {
    super.initState();
    _controller = RavenMerchantController()..initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RavenMerchant'),
      ),
      body: Center(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            if (_controller.isLoading) {
              return const CircularProgressIndicator();
            }
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_controller.state.title),
                const SizedBox(height: 8),
                Text(
                  '${_controller.state.count}',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _controller.incrementCount,
        child: const Icon(Icons.add),
      ),
    );
  }
}
