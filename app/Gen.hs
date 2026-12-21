{-# LANGUAGE RankNTypes #-}
module Gen where

import Utils

import Control.Lens
import Data.List (transpose)
import System.Random

slice :: Traversable f => Int -> Int -> Traversal' (f a) a
slice start len = dropping start (taking len traversed)

sqbox :: a -> [[a]] -> IO [[a]]
sqbox x i = do
  a <- randomRIO (0, pred (length i))
  b <- randomRIO (a, pred (length i))
  c <- randomRIO (0, pred (length (transpose i)))
  d <- randomRIO (c, pred (length (transpose i)))
  return $ i & slice a (b - a) . slice c (d - c) .~ x

blot :: a -> [[a]] -> IO [[a]]
blot x i = do
  a <- randomRIO (0, pred (length i))
  b <- randomRIO (0, pred (length (transpose i)))
  return $ i & ix a . ix b .~ x

main :: IO ()
main = do
  let a = replicate 10 (replicate 10 ' ')
  b <- sqbox '1' a
    >>= sqbox '1'
    >>= sqbox '5'
  putStrLn (unlines b)
