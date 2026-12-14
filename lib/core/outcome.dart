sealed class Outcome<T> {
  const Outcome();

  bool get isOk => this is Ok<T>;
  bool get isErr => this is Err<T>;
  T? get value => switch (this) {
        Ok<T>(:final value) => value,
        Err<T>() => null,
      };
  String? get error => switch (this) {
        Ok<T>() => null,
        Err<T>(:final message) => message,
      };
}

final class Ok<T> extends Outcome<T> {
  const Ok(this.value);
  @override
  final T value;
}

final class Err<T> extends Outcome<T> {
  const Err(this.message);
  final String message;
}
