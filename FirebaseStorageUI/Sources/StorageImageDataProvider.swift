//
//  Copyright (c) 2019 Google Inc.
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

import FirebaseStorage
import Foundation
import Kingfisher
import os

/// A Kingfisher `ImageDataProvider` that downloads an image from a Firebase Storage reference.
///
/// Images are cached under the reference's `gs://bucket/path` URL, so the same object is served
/// from Kingfisher's memory and disk caches without hitting Storage again.
///
/// ```swift
/// let reference = Storage.storage().reference(withPath: "images/stars.jpg")
/// imageView.kf.setImage(with: StorageImageDataProvider(storageReference: reference))
/// ```
///
/// For `UIImageView`, `imageView.kf.setImage(with: reference)` wraps this for you.
// StorageReference isn't marked Sendable, but it is an immutable (storage, path) pair.
public struct StorageImageDataProvider: ImageDataProvider, @unchecked Sendable {
  /// The maximum image download size, in bytes, used when none is given. Defaults to 10 MB.
  public nonisolated(unsafe) static var defaultMaxImageSize: Int64 = 10_000_000

  /// The Storage object the image is downloaded from.
  public let storageReference: StorageReference

  /// The maximum download size, in bytes. Larger objects fail with a Storage error.
  public let maxImageSize: Int64

  private let progressBlock: (@Sendable (Progress) -> Void)?

  /// - Parameters:
  ///   - storageReference: A Firebase Storage reference containing an image.
  ///   - maxImageSize: The maximum download size, in bytes.
  ///   - progressBlock: Called with the download progress, on Storage's callback queue.
  public init(storageReference: StorageReference,
              maxImageSize: Int64 = StorageImageDataProvider.defaultMaxImageSize,
              progressBlock: (@Sendable (Progress) -> Void)? = nil) {
    self.storageReference = storageReference
    self.maxImageSize = maxImageSize
    self.progressBlock = progressBlock
  }

  public var cacheKey: String {
    "gs://\(storageReference.bucket)/\(storageReference.fullPath)"
  }

  public var contentURL: URL? {
    let path = storageReference.fullPath
      .addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? storageReference.fullPath
    return URL(string: "gs://\(storageReference.bucket)/\(path)")
  }

  public func data() async throws -> Data {
    let download = DownloadHandle()
    return try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        let task = storageReference.getData(maxSize: maxImageSize) { data, error in
          if download.isCancelled {
            continuation.resume(throwing: CancellationError())
          } else if let data {
            continuation.resume(returning: data)
          } else {
            continuation.resume(throwing: error ?? StorageError.unknown(message: "No image data",
                                                                        serverError: [:]))
          }
        }
        if let progressBlock {
          task.observe(.progress) { snapshot in
            if let progress = snapshot.progress {
              progressBlock(progress)
            }
          }
        }
        download.start(task)
      }
    } onCancel: {
      download.cancel()
    }
  }
}

/// Lets the cancellation handler reach the Storage task, which may not have started yet.
private final class DownloadHandle: Sendable {
  private struct State {
    var task: StorageDownloadTask?
    var isCancelled = false
  }

  private let state = OSAllocatedUnfairLock(initialState: State())

  var isCancelled: Bool {
    state.withLock { $0.isCancelled }
  }

  func start(_ task: StorageDownloadTask) {
    let cancelled = state.withLock { state in
      state.task = task
      return state.isCancelled
    }
    if cancelled {
      task.cancel()
    }
  }

  func cancel() {
    let task = state.withLock { state in
      state.isCancelled = true
      return state.task
    }
    task?.cancel()
  }
}
