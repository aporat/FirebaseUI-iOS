# FirebaseUI for iOS — Storage

## Using FirebaseUI to download and display images

[Cloud Storage for Firebase][firebase-storage] provides secure file uploads and downloads for your Firebase apps,
regardless of network quality. You can use it to store images, audio, video, or other
user-generated content. Cloud Storage is a powerful, simple,
and cost-effective object storage service.

FirebaseUI provides bindings to download an image file stored in Cloud Storage
from a [`StorageReference`][storage-reference] and display it using the
[Kingfisher][kingfisher] library. Downloads go through the Firebase Storage SDK, so they
respect your Storage security rules and don't need public download URLs.

To load an image from a `StorageReference`, use the `kf.setImage(with:)` extension on `UIImageView`:

```swift
import FirebaseStorage
import FirebaseStorageUI
import Kingfisher

// Reference to an image file in Cloud Storage
let reference: StorageReference = ...

// UIImageView in your ViewController
let imageView: UIImageView = ...

// Load the image
imageView.kf.setImage(with: reference, placeholder: placeholderImage)

// Allow larger images (the default limit is 10 MB) and use any Kingfisher options
imageView.kf.setImage(with: reference,
                      maxImageSize: 20_000_000,
                      placeholder: placeholderImage,
                      options: [.transition(.fade(0.2))]) { result in
  // ...
}

// Use the provider directly anywhere Kingfisher takes an image source
let provider = StorageImageDataProvider(storageReference: reference)
KingfisherManager.shared.retrieveImage(with: .provider(provider)) { result in
  // ...
}
```

Images are cached under their `gs://bucket/path` key in Kingfisher's memory and disk caches,
so repeated loads are fast and conserve bandwidth. Cancelling the returned `DownloadTask`
(or calling `imageView.kf.cancelDownloadTask()`) cancels the Storage download.
For more on caching, see [Kingfisher's cheat sheet][kingfisher-cache].

[firebase-storage]: https://firebase.google.com/docs/storage/
[kingfisher]: https://github.com/onevcat/Kingfisher
[storage-reference]: https://firebase.google.com/docs/reference/swift/firebasestorage/api/reference/Classes/StorageReference
[kingfisher-cache]: https://github.com/onevcat/Kingfisher/wiki/Cheat-Sheet#cache
